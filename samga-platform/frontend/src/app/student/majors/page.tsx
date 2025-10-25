'use client';

import { useEffect, useState } from 'react';
import { useRouter } from 'next/navigation';
import Layout from '@/components/layout/Layout';
import { majorsApi } from '@/lib/api';
import { Major } from '@/types';
import { BookOpen, ChevronRight } from 'lucide-react';

export default function MajorsPage() {
  const [majors, setMajors] = useState<Major[]>([]);
  const [loading, setLoading] = useState(true);
  const [search, setSearch] = useState('');
  const router = useRouter();

  useEffect(() => {
    loadMajors();
  }, []);

  const loadMajors = async () => {
    try {
      const { data } = await majorsApi.list();
      setMajors(data);
    } catch (error) {
      console.error('Error loading majors:', error);
    } finally {
      setLoading(false);
    }
  };

  const filteredMajors = majors.filter(major =>
    major.title_kk.toLowerCase().includes(search.toLowerCase()) ||
    major.title_ru?.toLowerCase().includes(search.toLowerCase()) ||
    major.code.toLowerCase().includes(search.toLowerCase())
  );

  return (
    <Layout>
      <div className="space-y-6">
        <div>
          <h1 className="text-3xl font-bold text-gray-900">Выберите специальность</h1>
          <p className="mt-2 text-gray-600">
            Выберите вашу специальность для подготовки к магистратуре
          </p>
        </div>

        <div className="bg-white rounded-lg shadow-sm p-4">
          <input
            type="text"
            placeholder="Поиск специальности..."
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            className="w-full px-4 py-2 border border-gray-300 rounded-md focus:ring-2 focus:ring-primary-500 focus:border-transparent"
          />
        </div>

        {loading ? (
          <div className="flex justify-center py-12">
            <div className="animate-spin rounded-full h-12 w-12 border-b-2 border-primary-600"></div>
          </div>
        ) : (
          <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6">
            {filteredMajors.map((major) => (
              <div
                key={major.id}
                onClick={() => router.push(`/student/majors/${major.code}`)}
                className="bg-white rounded-lg shadow-sm p-6 hover:shadow-md transition-shadow cursor-pointer border border-gray-200 hover:border-primary-500"
              >
                <div className="flex items-start justify-between">
                  <div className="flex-1">
                    <div className="flex items-center gap-2 mb-2">
                      <BookOpen className="text-primary-600" size={20} />
                      <span className="text-sm font-semibold text-primary-600">
                        {major.code}
                      </span>
                    </div>
                    <h3 className="text-lg font-semibold text-gray-900 mb-2">
                      {major.title_kk}
                    </h3>
                    {major.title_ru && (
                      <p className="text-sm text-gray-600 mb-3">{major.title_ru}</p>
                    )}
                    <div className="space-y-1">
                      {major.categories.map((category, idx) => (
                        <div key={idx} className="text-xs text-gray-500 flex items-center gap-1">
                          <div className="w-1.5 h-1.5 rounded-full bg-primary-400"></div>
                          {category}
                        </div>
                      ))}
                    </div>
                  </div>
                  <ChevronRight className="text-gray-400 flex-shrink-0" size={20} />
                </div>
              </div>
            ))}
          </div>
        )}

        {!loading && filteredMajors.length === 0 && (
          <div className="text-center py-12 text-gray-500">
            Специальности не найдены
          </div>
        )}
      </div>
    </Layout>
  );
}
