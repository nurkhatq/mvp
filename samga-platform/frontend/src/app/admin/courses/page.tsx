'use client';

import { useEffect, useState } from 'react';
import Layout from '@/components/layout/Layout';
import { coursesApi, majorsApi } from '@/lib/api';
import { Course, Major } from '@/types';
import { BookOpen, Plus, Edit } from 'lucide-react';

export default function AdminCoursesPage() {
  const [courses, setCourses] = useState<Course[]>([]);
  const [majors, setMajors] = useState<Major[]>([]);
  const [loading, setLoading] = useState(true);
  const [filter, setFilter] = useState<string>('all');

  useEffect(() => {
    loadData();
  }, []);

  const loadData = async () => {
    try {
      const [coursesRes, majorsRes] = await Promise.all([
        coursesApi.list(),
        majorsApi.list()
      ]);
      setCourses(coursesRes.data);
      setMajors(majorsRes.data);
    } catch (error) {
      console.error('Error loading data:', error);
    } finally {
      setLoading(false);
    }
  };

  const getCourseTypeLabel = (type: string) => {
    const labels = {
      english: 'Английский',
      tgo: 'ТГО',
      profile: 'Профильный'
    };
    return labels[type as keyof typeof labels] || type;
  };

  const getCourseTypeColor = (type: string) => {
    const colors = {
      english: 'bg-blue-100 text-blue-800',
      tgo: 'bg-green-100 text-green-800',
      profile: 'bg-purple-100 text-purple-800'
    };
    return colors[type as keyof typeof colors] || 'bg-gray-100 text-gray-800';
  };

  const filteredCourses = filter === 'all' 
    ? courses 
    : courses.filter(c => c.course_type === filter);

  if (loading) {
    return (
      <Layout>
        <div className="flex justify-center py-12">
          <div className="animate-spin rounded-full h-12 w-12 border-b-2 border-primary-600"></div>
        </div>
      </Layout>
    );
  }

  return (
    <Layout>
      <div className="space-y-6">
        <div className="flex items-center justify-between">
          <div>
            <h1 className="text-3xl font-bold text-gray-900">Управление курсами</h1>
            <p className="mt-2 text-gray-600">
              Всего курсов: {courses.length}
            </p>
          </div>
          <button className="px-6 py-3 bg-primary-600 text-white rounded-md hover:bg-primary-700 flex items-center gap-2">
            <Plus size={20} />
            Добавить курс
          </button>
        </div>

        <div className="bg-white rounded-lg shadow-sm p-4">
          <div className="flex gap-2">
            <button
              onClick={() => setFilter('all')}
              className={`px-4 py-2 rounded-md ${
                filter === 'all'
                  ? 'bg-primary-600 text-white'
                  : 'bg-gray-100 text-gray-700 hover:bg-gray-200'
              }`}
            >
              Все ({courses.length})
            </button>
            <button
              onClick={() => setFilter('english')}
              className={`px-4 py-2 rounded-md ${
                filter === 'english'
                  ? 'bg-primary-600 text-white'
                  : 'bg-gray-100 text-gray-700 hover:bg-gray-200'
              }`}
            >
              Английский ({courses.filter(c => c.course_type === 'english').length})
            </button>
            <button
              onClick={() => setFilter('tgo')}
              className={`px-4 py-2 rounded-md ${
                filter === 'tgo'
                  ? 'bg-primary-600 text-white'
                  : 'bg-gray-100 text-gray-700 hover:bg-gray-200'
              }`}
            >
              ТГО ({courses.filter(c => c.course_type === 'tgo').length})
            </button>
            <button
              onClick={() => setFilter('profile')}
              className={`px-4 py-2 rounded-md ${
                filter === 'profile'
                  ? 'bg-primary-600 text-white'
                  : 'bg-gray-100 text-gray-700 hover:bg-gray-200'
              }`}
            >
              Профильные ({courses.filter(c => c.course_type === 'profile').length})
            </button>
          </div>
        </div>

        <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6">
          {filteredCourses.map((course) => (
            <div key={course.id} className="bg-white rounded-lg shadow-sm p-6 border border-gray-200">
              <div className="flex items-start justify-between mb-4">
                <BookOpen className="text-primary-600" size={24} />
                <span className={`px-3 py-1 rounded-full text-xs font-medium ${getCourseTypeColor(course.course_type)}`}>
                  {getCourseTypeLabel(course.course_type)}
                </span>
              </div>
              
              <h3 className="text-lg font-semibold text-gray-900 mb-2">
                {course.title}
              </h3>
              
              <div className="space-y-2 mb-4">
                <div className="text-sm text-gray-600">
                  <span className="font-medium">Код:</span> {course.code}
                </div>
                {course.major_code && (
                  <div className="text-sm text-gray-600">
                    <span className="font-medium">Специальность:</span> {course.major_code}
                  </div>
                )}
                <div className="text-sm text-gray-600">
                  <span className="font-medium">Цена:</span> {course.price.toLocaleString()} ₸
                </div>
              </div>
              
              <button className="w-full px-4 py-2 bg-gray-100 text-gray-700 rounded-md hover:bg-gray-200 flex items-center justify-center gap-2">
                <Edit size={16} />
                Редактировать
              </button>
            </div>
          ))}
        </div>
      </div>
    </Layout>
  );
}
