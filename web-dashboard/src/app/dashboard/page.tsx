'use client';

import { useEffect, useState } from 'react';
import Link from 'next/link';
import apiClient from '@/lib/api/apiClient';
import { Product, Transaction } from '@/types/api.types';

interface Stats {
    todaySales: number;
    transactionCount: number;
    totalProducts: number;
    lowStockCount: number;
}

export default function DashboardPage() {
    const [stats, setStats] = useState<Stats>({
        todaySales: 0,
        transactionCount: 0,
        totalProducts: 0,
        lowStockCount: 0,
    });
    const [recentTransactions, setRecentTransactions] = useState<Transaction[]>([]);
    const [loading, setLoading] = useState(true);

    useEffect(() => {
        loadDashboardData();
    }, []);

    const loadDashboardData = async () => {
        try {
            const [productsRes, transactionsRes] = await Promise.all([
                apiClient.get<Product[]>('/products'),
                apiClient.get<Transaction[]>('/transactions'),
            ]);

            const products = productsRes.data;
            const transactions = transactionsRes.data;

            // Calculate stats
            const today = new Date().toDateString();
            const todayTransactions = transactions.filter(
                (t) => new Date(t.createdAt).toDateString() === today
            );

            setStats({
                todaySales: todayTransactions.reduce((sum, t) => sum + Number(t.totalAmount), 0),
                transactionCount: todayTransactions.length,
                totalProducts: products.length,
                lowStockCount: products.filter((p) => p.stock < 10).length,
            });

            setRecentTransactions(transactions.slice(0, 5));
        } catch (error) {
            console.error('Failed to load dashboard data:', error);
        } finally {
            setLoading(false);
        }
    };

    if (loading) {
        return (
            <div className="flex items-center justify-center h-full">
                <div className="animate-spin rounded-full h-12 w-12 border-t-2 border-b-2 border-blue-500"></div>
            </div>
        );
    }

    return (
        <div>
            <div className="mb-8">
                <h1 className="text-3xl font-bold text-gray-800">Dashboard</h1>
                <p className="text-gray-600">Welcome back! Here&apos;s your overview.</p>
            </div>

            {/* Stats Cards */}
            <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-4 gap-6 mb-8">
                <StatCard
                    title="Today's Sales"
                    value={`₱${stats.todaySales.toLocaleString()}`}
                    icon="💰"
                    color="bg-green-500"
                />
                <StatCard
                    title="Transactions"
                    value={stats.transactionCount.toString()}
                    icon="🧾"
                    color="bg-blue-500"
                />
                <StatCard
                    title="Total Products"
                    value={stats.totalProducts.toString()}
                    icon="📦"
                    color="bg-purple-500"
                />
                <StatCard
                    title="Low Stock Alert"
                    value={stats.lowStockCount.toString()}
                    icon="⚠️"
                    color="bg-red-500"
                />
            </div>

            {/* Quick Actions */}
            <div className="grid grid-cols-1 lg:grid-cols-2 gap-6">
                {/* Recent Transactions */}
                <div className="bg-white rounded-xl shadow-lg p-6">
                    <div className="flex justify-between items-center mb-4">
                        <h2 className="text-xl font-bold text-gray-800">Recent Transactions</h2>
                        <Link href="/dashboard/transactions" className="text-blue-600 hover:underline text-sm">
                            View All
                        </Link>
                    </div>
                    {recentTransactions.length === 0 ? (
                        <p className="text-gray-500">No transactions yet</p>
                    ) : (
                        <div className="space-y-4">
                            {recentTransactions.map((t) => (
                                <div key={t.id} className="flex justify-between items-center p-3 bg-gray-50 rounded-lg">
                                    <div>
                                        <p className="font-medium text-gray-800">Order #{t.id}</p>
                                        <p className="text-sm text-gray-500">{t.paymentMethod}</p>
                                    </div>
                                    <div className="text-right">
                                        <p className="font-bold text-green-600">₱{Number(t.totalAmount).toLocaleString()}</p>
                                        <p className="text-xs text-gray-400">{new Date(t.createdAt).toLocaleDateString()}</p>
                                    </div>
                                </div>
                            ))}
                        </div>
                    )}
                </div>

                {/* Quick Actions */}
                <div className="bg-white rounded-xl shadow-lg p-6">
                    <h2 className="text-xl font-bold text-gray-800 mb-4">Quick Actions</h2>
                    <div className="grid grid-cols-2 gap-4">
                        <Link
                            href="/dashboard/products/new"
                            className="flex flex-col items-center justify-center p-6 bg-gradient-to-br from-blue-500 to-blue-600 text-white rounded-xl hover:from-blue-600 hover:to-blue-700 transition-all"
                        >
                            <span className="text-3xl mb-2">➕</span>
                            <span className="font-medium">Add Product</span>
                        </Link>
                        <Link
                            href="/dashboard/transactions"
                            className="flex flex-col items-center justify-center p-6 bg-gradient-to-br from-green-500 to-green-600 text-white rounded-xl hover:from-green-600 hover:to-green-700 transition-all"
                        >
                            <span className="text-3xl mb-2">📊</span>
                            <span className="font-medium">View Sales</span>
                        </Link>
                        <Link
                            href="/dashboard/products"
                            className="flex flex-col items-center justify-center p-6 bg-gradient-to-br from-purple-500 to-purple-600 text-white rounded-xl hover:from-purple-600 hover:to-purple-700 transition-all"
                        >
                            <span className="text-3xl mb-2">📦</span>
                            <span className="font-medium">Manage Stock</span>
                        </Link>
                        <Link
                            href="/dashboard/users"
                            className="flex flex-col items-center justify-center p-6 bg-gradient-to-br from-orange-500 to-orange-600 text-white rounded-xl hover:from-orange-600 hover:to-orange-700 transition-all"
                        >
                            <span className="text-3xl mb-2">👥</span>
                            <span className="font-medium">Users</span>
                        </Link>
                    </div>
                </div>
            </div>
        </div>
    );
}

function StatCard({ title, value, icon, color }: { title: string; value: string; icon: string; color: string }) {
    return (
        <div className="bg-white rounded-xl shadow-lg p-6 flex items-center gap-4">
            <div className={`${color} w-14 h-14 rounded-xl flex items-center justify-center text-2xl`}>
                {icon}
            </div>
            <div>
                <p className="text-gray-500 text-sm">{title}</p>
                <p className="text-2xl font-bold text-gray-800">{value}</p>
            </div>
        </div>
    );
}
