'use client';

import Link from 'next/link';
import { usePathname } from 'next/navigation';
import { authService } from '@/features/auth/authService';

const navItems = [
    { name: 'Dashboard', href: '/dashboard', icon: '📊' },
    { name: 'Products', href: '/dashboard/products', icon: '📦' },
    { name: 'Transactions', href: '/dashboard/transactions', icon: '💰' },
    { name: 'Users', href: '/dashboard/users', icon: '👥' },
    { name: 'Reports', href: '/dashboard/reports', icon: '📈' },
    { name: 'Settings', href: '/dashboard/settings', icon: '⚙️' },
];

export default function Sidebar() {
    const pathname = usePathname();
    const user = authService.getUser();

    const handleLogout = () => {
        authService.logout();
    };

    return (
        <aside className="w-64 bg-gray-900 min-h-screen flex flex-col">
            {/* Logo */}
            <div className="p-6 border-b border-gray-800">
                <h1 className="text-xl font-bold text-white">🛒 POS System</h1>
                <p className="text-gray-400 text-sm mt-1">Back Office</p>
            </div>

            {/* Navigation */}
            <nav className="flex-1 p-4">
                <ul className="space-y-2">
                    {navItems.map((item) => {
                        const isActive = pathname === item.href || pathname?.startsWith(item.href + '/');
                        return (
                            <li key={item.name}>
                                <Link
                                    href={item.href}
                                    className={`flex items-center gap-3 px-4 py-3 rounded-lg transition-all duration-200 ${isActive
                                            ? 'bg-blue-600 text-white'
                                            : 'text-gray-400 hover:bg-gray-800 hover:text-white'
                                        }`}
                                >
                                    <span className="text-lg">{item.icon}</span>
                                    <span className="font-medium">{item.name}</span>
                                </Link>
                            </li>
                        );
                    })}
                </ul>
            </nav>

            {/* User Info */}
            <div className="p-4 border-t border-gray-800">
                <div className="flex items-center gap-3 mb-4">
                    <div className="w-10 h-10 rounded-full bg-blue-600 flex items-center justify-center text-white font-bold">
                        {user?.name?.charAt(0) || 'U'}
                    </div>
                    <div>
                        <p className="text-white font-medium text-sm">{user?.name || 'User'}</p>
                        <p className="text-gray-400 text-xs">{user?.role || 'Role'}</p>
                    </div>
                </div>
                <button
                    onClick={handleLogout}
                    className="w-full py-2 px-4 bg-gray-800 text-gray-300 rounded-lg hover:bg-red-600 hover:text-white transition-all duration-200"
                >
                    Logout
                </button>
            </div>
        </aside>
    );
}
