'use client';

import { useEffect, useState } from 'react';
import apiClient from '@/lib/api/apiClient';
import { Transaction } from '@/types/api.types';

export default function TransactionsPage() {
    const [transactions, setTransactions] = useState<Transaction[]>([]);
    const [loading, setLoading] = useState(true);
    const [filter, setFilter] = useState<'all' | 'today' | 'week'>('all');

    useEffect(() => {
        loadTransactions();
    }, []);

    const loadTransactions = async () => {
        try {
            const response = await apiClient.get<Transaction[]>('/transactions');
            setTransactions(response.data);
        } catch (error) {
            console.error('Failed to load transactions:', error);
        } finally {
            setLoading(false);
        }
    };

    const filteredTransactions = transactions.filter((t) => {
        const date = new Date(t.createdAt);
        const now = new Date();

        if (filter === 'today') {
            return date.toDateString() === now.toDateString();
        } else if (filter === 'week') {
            const weekAgo = new Date(now.setDate(now.getDate() - 7));
            return date >= weekAgo;
        }
        return true;
    });

    const totalSales = filteredTransactions.reduce((sum, t) => sum + Number(t.totalAmount), 0);

    if (loading) {
        return (
            <div className="flex items-center justify-center h-full">
                <div className="animate-spin rounded-full h-12 w-12 border-t-2 border-b-2 border-blue-500"></div>
            </div>
        );
    }

    return (
        <div>
            <div className="flex justify-between items-center mb-8">
                <div>
                    <h1 className="text-3xl font-bold text-gray-800">Transactions</h1>
                    <p className="text-gray-600">View and manage sales history</p>
                </div>
                <div className="bg-green-100 px-6 py-3 rounded-lg">
                    <p className="text-sm text-green-600">Total Sales</p>
                    <p className="text-2xl font-bold text-green-700">₱{totalSales.toLocaleString()}</p>
                </div>
            </div>

            {/* Filter Tabs */}
            <div className="flex gap-2 mb-6">
                {(['all', 'today', 'week'] as const).map((f) => (
                    <button
                        key={f}
                        onClick={() => setFilter(f)}
                        className={`px-4 py-2 rounded-lg font-medium transition-all ${filter === f
                                ? 'bg-blue-600 text-white'
                                : 'bg-gray-200 text-gray-700 hover:bg-gray-300'
                            }`}
                    >
                        {f === 'all' ? 'All Time' : f === 'today' ? 'Today' : 'This Week'}
                    </button>
                ))}
            </div>

            {/* Transactions Table */}
            <div className="bg-white rounded-xl shadow-lg overflow-hidden">
                <table className="w-full">
                    <thead className="bg-gray-50">
                        <tr>
                            <th className="px-6 py-4 text-left text-sm font-semibold text-gray-600">Order ID</th>
                            <th className="px-6 py-4 text-left text-sm font-semibold text-gray-600">Date</th>
                            <th className="px-6 py-4 text-left text-sm font-semibold text-gray-600">Cashier</th>
                            <th className="px-6 py-4 text-left text-sm font-semibold text-gray-600">Items</th>
                            <th className="px-6 py-4 text-left text-sm font-semibold text-gray-600">Payment</th>
                            <th className="px-6 py-4 text-left text-sm font-semibold text-gray-600">Total</th>
                            <th className="px-6 py-4 text-left text-sm font-semibold text-gray-600">Status</th>
                        </tr>
                    </thead>
                    <tbody className="divide-y divide-gray-200">
                        {filteredTransactions.length === 0 ? (
                            <tr>
                                <td colSpan={7} className="px-6 py-8 text-center text-gray-500">
                                    No transactions found
                                </td>
                            </tr>
                        ) : (
                            filteredTransactions.map((t) => (
                                <tr key={t.id} className="hover:bg-gray-50">
                                    <td className="px-6 py-4 font-medium text-gray-800">#{t.id}</td>
                                    <td className="px-6 py-4 text-gray-600">
                                        {new Date(t.createdAt).toLocaleString()}
                                    </td>
                                    <td className="px-6 py-4 text-gray-600">{t.user?.name || 'N/A'}</td>
                                    <td className="px-6 py-4 text-gray-600">{t.items?.length || 0} items</td>
                                    <td className="px-6 py-4">
                                        <span className="px-3 py-1 bg-blue-100 text-blue-700 rounded-full text-sm">
                                            {t.paymentMethod}
                                        </span>
                                    </td>
                                    <td className="px-6 py-4 font-bold text-green-600">
                                        ₱{Number(t.totalAmount).toLocaleString()}
                                    </td>
                                    <td className="px-6 py-4">
                                        <span
                                            className={`px-3 py-1 rounded-full text-sm font-medium ${t.status === 'COMPLETED'
                                                    ? 'bg-green-100 text-green-700'
                                                    : t.status === 'PENDING'
                                                        ? 'bg-yellow-100 text-yellow-700'
                                                        : 'bg-red-100 text-red-700'
                                                }`}
                                        >
                                            {t.status}
                                        </span>
                                    </td>
                                </tr>
                            ))
                        )}
                    </tbody>
                </table>
            </div>
        </div>
    );
}
