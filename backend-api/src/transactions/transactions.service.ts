import { Injectable, BadRequestException } from '@nestjs/common';
import { PrismaService } from '../prisma/prisma.service';
import { Prisma, PaymentMethod, TransactionStatus } from '@prisma/client';

@Injectable()
export class TransactionsService {
    constructor(private readonly prisma: PrismaService) { }

    async create(userId: number, data: {
        items: { productId: number; quantity: number }[];
        paymentMethod: PaymentMethod;
    }) {
        const { items, paymentMethod } = data;

        // Calculate total and prepare transaction items
        let totalAmount = 0;
        const transactionItemsData: { productId: number; quantity: number; price: Prisma.Decimal }[] = [];

        // 1. Verify stock and calculate total price
        // We need to fetch product details to get the price
        for (const item of items) {
            const product = await this.prisma.product.findUnique({
                where: { id: item.productId },
            });

            if (!product) {
                throw new BadRequestException(`Product with ID ${item.productId} not found`);
            }

            if (product.stock < item.quantity) {
                throw new BadRequestException(`Insufficient stock for product ${product.name}`);
            }

            totalAmount += Number(product.price) * item.quantity;
            transactionItemsData.push({
                productId: item.productId,
                quantity: item.quantity,
                price: product.price,
            });
        }

        // 2. Execute transaction atomically
        return this.prisma.$transaction(async (prisma) => {
            // Create Transaction
            const transaction = await prisma.transaction.create({
                data: {
                    userId,
                    paymentMethod,
                    totalAmount: new Prisma.Decimal(totalAmount),
                    status: TransactionStatus.COMPLETED, // Assuming immediate completion for POS
                    items: {
                        create: transactionItemsData,
                    },
                },
                include: {
                    items: {
                        include: { product: true }
                    }
                }
            });

            // Update Stock for each item
            for (const item of items) {
                await prisma.product.update({
                    where: { id: item.productId },
                    data: {
                        stock: {
                            decrement: item.quantity,
                        },
                    },
                });
            }

            return transaction;
        });
    }

    async findAll() {
        return this.prisma.transaction.findMany({
            include: {
                user: {
                    select: { id: true, name: true, email: true }
                },
                items: {
                    include: { product: true }
                }
            },
            orderBy: { createdAt: 'desc' }
        });
    }

    async findOne(id: number) {
        return this.prisma.transaction.findUnique({
            where: { id },
            include: {
                user: true,
                items: {
                    include: { product: true }
                }
            }
        });
    }
}
