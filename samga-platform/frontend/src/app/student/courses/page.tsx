'use client';

import { useEffect, useState } from 'react';
import { useRouter } from 'next/navigation';
import Layout from '@/components/layout/Layout';
import { coursesApi } from '@/lib/api';
import { Course } from '@/types';
import { BookOpen, Lock, Play } from 'lucide-react';

export default function MyCoursesPage() {
  const [courses, setCourses] = useState<Course[]>([]);
  const [loading, setLoading] = useState(true);
  const router = useRouter();

  useEffect(() => {
    loadCourses();
  }, []);

  const loadCourses = async () => {
    try {
      const { data } = await coursesApi.my();
      setCourses(data);
    } catch (error) {
      console.error('Error loading courses:', error);
    } finally {
      setLoading(false);
    }
  };

  const getCourseTypeLabel = (type: string) => {
    const labels = {
      english: 'Английский язык',
      tgo: 'ТГО',
      profile: 'Профильный предмет'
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

  return (
    <Layout>
      <div className="space-y-6">
        <div>
          <h1 className="text-3xl font-bold text-gray-900">Мои курсы</h1>
          <p className="mt-2 text-gray-600">
            Курсы к которым у вас есть доступ
          </p>
        </div>

        {loading ? (
          <div className="flex justify-center py-12">
            <div className="animate-spin rounded-full h-12 w-12 border-b-2 border-primary-600"></div>
          </div>
        ) : courses.length === 0 ? (
          <div className="bg-white rounded-lg shadow-sm p-12 text-center">
            <Lock className="mx-auto text-gray-400 mb-4" size={48} />
            <h3 className="text-xl font-semibold text-gray-900 mb-2">
              У вас нет доступа к курсам
            </h3>
            <p className="text-gray-600 mb-6">
              Обратитесь к администратору для получения доступа
            </p>
            <button
              onClick={() => router.push('/student/majors')}
              className="px-6 py-3 bg-primary-600 text-white rounded-md hover:bg-primary-700"
            >
              Выбрать специальность
            </button>
          </div>
        ) : (
          <div className="grid grid-cols-1 md:grid-cols-2 lg:grid-cols-3 gap-6">
            {courses.map((course) => (
              <div
                key={course.id}
                onClick={() => router.push(`/student/courses/${course.id}`)}
                className="bg-white rounded-lg shadow-sm p-6 hover:shadow-md transition-shadow cursor-pointer border border-gray-200 hover:border-primary-500"
              >
                <div className="flex items-start justify-between mb-4">
                  <BookOpen className="text-primary-600" size={24} />
                  <span className={`px-3 py-1 rounded-full text-xs font-medium ${getCourseTypeColor(course.course_type)}`}>
                    {getCourseTypeLabel(course.course_type)}
                  </span>
                </div>
                
                <h3 className="text-lg font-semibold text-gray-900 mb-2">
                  {course.title}
                </h3>
                
                <div className="text-sm text-gray-600 mb-4">
                  Код: {course.code}
                </div>
                
                <div className="flex items-center justify-between pt-4 border-t">
                  <span className="text-sm text-gray-500">
                    {course.price.toLocaleString()} ₸
                  </span>
                  <button className="flex items-center gap-2 text-primary-600 hover:text-primary-700 font-medium">
                    <Play size={16} />
                    Начать
                  </button>
                </div>
              </div>
            ))}
          </div>
        )}
      </div>
    </Layout>
  );
}
