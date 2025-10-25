'use client';

import { useAuthStore } from '@/lib/store';
import { useRouter } from 'next/navigation';
import Link from 'next/link';
import { LogOut, User, BookOpen, Upload, Users } from 'lucide-react';

export default function Layout({ children }: { children: React.ReactNode }) {
  const { user, logout } = useAuthStore();
  const router = useRouter();

  const handleLogout = () => {
    logout();
    router.push('/auth/login');
  };

  if (!user) return <>{children}</>;

  const navItems = [
    { label: 'Специальности', href: '/student/majors', icon: BookOpen, roles: ['student'] },
    { label: 'Мои курсы', href: '/student/courses', icon: BookOpen, roles: ['student'] },
    { label: 'Загрузить тесты', href: '/methodist/upload', icon: Upload, roles: ['methodist', 'admin'] },
    { label: 'Пользователи', href: '/admin/users', icon: Users, roles: ['admin'] },
    { label: 'Курсы', href: '/admin/courses', icon: BookOpen, roles: ['admin'] },
  ];

  const filteredNav = navItems.filter(item => item.roles.includes(user.role));

  return (
    <div className="min-h-screen bg-gray-50">
      <nav className="bg-white shadow-sm border-b">
        <div className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8">
          <div className="flex justify-between h-16">
            <div className="flex items-center space-x-8">
              <Link href="/" className="text-2xl font-bold text-primary-600">
                Samga
              </Link>
              
              <div className="hidden md:flex space-x-4">
                {filteredNav.map(item => {
                  const Icon = item.icon;
                  return (
                    <Link
                      key={item.href}
                      href={item.href}
                      className="flex items-center gap-2 px-3 py-2 rounded-md text-sm font-medium text-gray-700 hover:text-primary-600 hover:bg-primary-50 transition-colors"
                    >
                      <Icon size={18} />
                      {item.label}
                    </Link>
                  );
                })}
              </div>
            </div>

            <div className="flex items-center gap-4">
              <div className="flex items-center gap-2 text-sm">
                <User size={18} className="text-gray-600" />
                <span className="font-medium">{user.full_name}</span>
                <span className="text-gray-500">({user.role})</span>
              </div>
              
              <button
                onClick={handleLogout}
                className="flex items-center gap-2 px-4 py-2 text-sm font-medium text-red-600 hover:bg-red-50 rounded-md transition-colors"
              >
                <LogOut size={18} />
                Выход
              </button>
            </div>
          </div>
        </div>
      </nav>

      <main className="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-8">
        {children}
      </main>
    </div>
  );
}
