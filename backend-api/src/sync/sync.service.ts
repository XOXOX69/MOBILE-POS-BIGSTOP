import { Injectable, Logger } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { QueueService } from '../queue/queue.service';
import { PaymentMethod } from '@prisma/client';

export interface OfflineTransaction {
  localId: string;
  items: { productId: number; quantity: number; price: number }[];
  total: number;
  paymentMethod: string;
  createdAt: string;
  posId: string;
}

export interface SyncRequest {
  posId: string;
  lastSyncTimestamp: string;
  offlineTransactions: OfflineTransaction[];
}

export interface SyncResponse {
  success: boolean;
  syncedTransactions: { localId: string; serverId: number }[];
  failedTransactions: { localId: string; error: string }[];
  products: any[];
  serverTimestamp: string;
}

@Injectable()
export class SyncService {
  private readonly logger = new Logger(SyncService.name);

  constructor(
    private prisma: PrismaService,
    private queueService: QueueService,
  ) {}

  async processSync(data: SyncRequest): Promise<SyncResponse> {
    this.logger.log(`Processing sync for POS ${data.posId}`);

    const syncedTransactions: { localId: string; serverId: number }[] = [];
    const failedTransactions: { localId: string; error: string }[] = [];

    // Process offline transactions
    for (const tx of data.offlineTransactions) {
      try {
        // Queue for processing instead of direct DB write (better for high volume)
        const job = await this.queueService.queueTransaction({
          posId: data.posId,
          items: tx.items,
          total: tx.total,
          paymentMethod: tx.paymentMethod,
        });

        // For immediate response, also create directly
        const result = await this.prisma.$transaction(async (prisma) => {
          const transaction = await prisma.transaction.create({
            data: {
              totalAmount: tx.total,
              paymentMethod: tx.paymentMethod as PaymentMethod,
              status: 'COMPLETED',
              userId: 1, // Default user, should come from POS auth
              items: {
                create: tx.items.map(item => ({
                  productId: item.productId,
                  quantity: item.quantity,
                  price: item.price,
                })),
              },
            },
          });

          // Update stock
          for (const item of tx.items) {
            await prisma.product.update({
              where: { id: item.productId },
              data: { stock: { decrement: item.quantity } },
            });
          }

          return transaction;
        });

        syncedTransactions.push({
          localId: tx.localId,
          serverId: result.id,
        });
      } catch (error) {
        this.logger.error(`Failed to sync transaction ${tx.localId}: ${error.message}`);
        failedTransactions.push({
          localId: tx.localId,
          error: error.message,
        });
      }
    }

    // Get updated products since last sync
    const lastSync = new Date(data.lastSyncTimestamp);
    const updatedProducts = await this.prisma.product.findMany({
      where: {
        updatedAt: { gt: lastSync },
      },
    });

    return {
      success: failedTransactions.length === 0,
      syncedTransactions,
      failedTransactions,
      products: updatedProducts,
      serverTimestamp: new Date().toISOString(),
    };
  }

  // Get all data for initial POS setup
  async getFullCatalog() {
    const [products, categories] = await Promise.all([
      this.prisma.product.findMany({
        where: { isActive: true } as any, // TODO: regenerate Prisma client to remove 'as any'
        orderBy: { name: 'asc' },
      }),
      this.prisma.product.findMany({
        select: { category: true },
        distinct: ['category'],
      }),
    ]);

    return {
      products,
      categories: categories.map(c => c.category).filter(Boolean),
      serverTimestamp: new Date().toISOString(),
    };
  }

  // Lightweight delta sync - only changed products
  async getDeltaSync(since: Date) {
    const products = await this.prisma.product.findMany({
      where: {
        updatedAt: { gt: since },
      },
    });

    return {
      products,
      serverTimestamp: new Date().toISOString(),
    };
  }
}
