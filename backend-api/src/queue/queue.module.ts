import { Module } from '@nestjs/common';
import { BullModule } from '@nestjs/bull';
import { TransactionProcessor } from './transaction.processor';
import { QueueService } from './queue.service';
import { PrismaModule } from '../prisma/prisma.module';

@Module({
  imports: [
    BullModule.registerQueue(
      { name: 'transactions' },
      { name: 'inventory-sync' },
      { name: 'notifications' },
    ),
    PrismaModule,
  ],
  providers: [TransactionProcessor, QueueService],
  exports: [QueueService],
})
export class QueueModule {}
