import { Injectable } from '@nestjs/common';
import { InjectQueue } from '@nestjs/bull';
import type { Queue } from 'bull';

@Injectable()
export class QueueService {
  constructor(
    @InjectQueue('transactions') private transactionQueue: Queue,
    @InjectQueue('inventory-sync') private inventoryQueue: Queue,
    @InjectQueue('notifications') private notificationQueue: Queue,
  ) {}

  // Queue a transaction for async processing (high-volume scenarios)
  async queueTransaction(data: {
    posId: string;
    items: any[];
    total: number;
    paymentMethod: string;
  }) {
    return this.transactionQueue.add('process', data, {
      attempts: 3,
      backoff: {
        type: 'exponential',
        delay: 1000,
      },
      removeOnComplete: 100,
      removeOnFail: 1000,
    });
  }

  // Queue inventory sync for multiple POS terminals
  async queueInventorySync(productIds: number[]) {
    return this.inventoryQueue.add('sync', { productIds }, {
      attempts: 5,
      delay: 100, // Small delay to batch requests
    });
  }

  // Queue notifications (low stock alerts, etc.)
  async queueNotification(data: {
    type: 'LOW_STOCK' | 'TRANSACTION_COMPLETE' | 'SYNC_REQUIRED';
    payload: any;
  }) {
    return this.notificationQueue.add('send', data, {
      attempts: 3,
    });
  }

  // Get queue statistics for monitoring
  async getQueueStats() {
    const [txWaiting, txActive, txCompleted, txFailed] = await Promise.all([
      this.transactionQueue.getWaitingCount(),
      this.transactionQueue.getActiveCount(),
      this.transactionQueue.getCompletedCount(),
      this.transactionQueue.getFailedCount(),
    ]);

    return {
      transactions: {
        waiting: txWaiting,
        active: txActive,
        completed: txCompleted,
        failed: txFailed,
      },
    };
  }
}
