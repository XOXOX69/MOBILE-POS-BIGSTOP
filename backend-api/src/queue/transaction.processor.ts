import { Process, Processor, OnQueueFailed } from '@nestjs/bull';
import { Logger } from '@nestjs/common';
import type { Job } from 'bull';
import { PrismaService } from '../prisma/prisma.service';
import { PaymentMethod } from '@prisma/client';

@Processor('transactions')
export class TransactionProcessor {
  private readonly logger = new Logger(TransactionProcessor.name);

  constructor(private prisma: PrismaService) {}

  @Process('process')
  async handleTransaction(job: Job<{
    posId: string;
    items: { productId: number; quantity: number; price: number }[];
    total: number;
    paymentMethod: string;
    userId?: number;
  }>) {
    this.logger.debug(`Processing transaction from POS ${job.data.posId}`);

    const { items, total, paymentMethod, userId } = job.data;

    // Use transaction to ensure data consistency
    const result = await this.prisma.$transaction(async (tx) => {
      // Create transaction record
      const transaction = await tx.transaction.create({
        data: {
          totalAmount: total,
          paymentMethod: paymentMethod as PaymentMethod,
          status: 'COMPLETED',
          userId: userId || 1,
          items: {
            create: items.map(item => ({
              productId: item.productId,
              quantity: item.quantity,
              price: item.price,
            })),
          },
        },
      });

      // Update inventory for each item
      for (const item of items) {
        await tx.product.update({
          where: { id: item.productId },
          data: {
            stock: { decrement: item.quantity },
          },
        });
      }

      return transaction;
    });

    this.logger.debug(`Transaction ${result.id} completed successfully`);
    return result;
  }

  @OnQueueFailed()
  onFailed(job: Job, error: Error) {
    this.logger.error(
      `Failed job ${job.id} of type ${job.name}: ${error.message}`,
      error.stack,
    );
  }
}
