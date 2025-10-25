#!/bin/bash
# Samga Education Platform - Часть 3: Финальная сборка
# Страницы студента, методиста, админа + запуск

set -e

echo "🚀 Samga Platform - Часть 3: ФИНАЛ"
echo "=================================="

# ==========================================
# STUDENT PAGES
# ==========================================

echo "👨‍🎓 Создаю страницы студента..."

# Student majors page
mkdir -p frontend/src/app/student/majors
cat > frontend/src/app/student/majors/page.tsx << 'EOF'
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
EOF

# Student courses page
mkdir -p frontend/src/app/student/courses
cat > frontend/src/app/student/courses/page.tsx << 'EOF'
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
EOF

# Student test page
mkdir -p frontend/src/app/student/test/[id]
cat > frontend/src/app/student/test/[id]/page.tsx << 'EOF'
'use client';

import { useEffect, useState } from 'react';
import { useParams, useRouter } from 'next/navigation';
import Layout from '@/components/layout/Layout';
import { testsApi } from '@/lib/api';
import { Test, TestResult } from '@/types';
import { Clock, CheckCircle, XCircle } from 'lucide-react';

export default function TestPage() {
  const params = useParams();
  const router = useRouter();
  const [test, setTest] = useState<Test | null>(null);
  const [loading, setLoading] = useState(true);
  const [answers, setAnswers] = useState<Record<string, string[]>>({});
  const [timeLeft, setTimeLeft] = useState(0);
  const [submitted, setSubmitted] = useState(false);
  const [result, setResult] = useState<TestResult | null>(null);

  useEffect(() => {
    loadTest();
  }, []);

  useEffect(() => {
    if (timeLeft > 0 && !submitted) {
      const timer = setTimeout(() => setTimeLeft(timeLeft - 1), 1000);
      return () => clearTimeout(timer);
    } else if (timeLeft === 0 && !submitted && test) {
      handleSubmit();
    }
  }, [timeLeft, submitted]);

  const loadTest = async () => {
    try {
      const { data } = await testsApi.get(params.id as string);
      setTest(data);
      setTimeLeft(data.time_limit_minutes * 60);
    } catch (error) {
      console.error('Error loading test:', error);
    } finally {
      setLoading(false);
    }
  };

  const handleAnswerChange = (questionId: string, optionKey: string, isMultiple: boolean) => {
    setAnswers(prev => {
      if (isMultiple) {
        const current = prev[questionId] || [];
        if (current.includes(optionKey)) {
          return { ...prev, [questionId]: current.filter(k => k !== optionKey) };
        } else {
          return { ...prev, [questionId]: [...current, optionKey] };
        }
      } else {
        return { ...prev, [questionId]: [optionKey] };
      }
    });
  };

  const handleSubmit = async () => {
    if (!test) return;
    
    setSubmitted(true);
    try {
      const timeSpent = (test.time_limit_minutes * 60) - timeLeft;
      const { data } = await testsApi.submit(test.id, {
        test_id: test.id,
        answers,
        time_spent_seconds: timeSpent
      });
      setResult(data);
    } catch (error) {
      console.error('Error submitting test:', error);
    }
  };

  const formatTime = (seconds: number) => {
    const mins = Math.floor(seconds / 60);
    const secs = seconds % 60;
    return `${mins}:${secs.toString().padStart(2, '0')}`;
  };

  if (loading) {
    return (
      <Layout>
        <div className="flex justify-center py-12">
          <div className="animate-spin rounded-full h-12 w-12 border-b-2 border-primary-600"></div>
        </div>
      </Layout>
    );
  }

  if (!test) {
    return (
      <Layout>
        <div className="text-center py-12">
          <p className="text-gray-600">Тест не найден</p>
        </div>
      </Layout>
    );
  }

  if (result) {
    return (
      <Layout>
        <div className="max-w-3xl mx-auto">
          <div className="bg-white rounded-lg shadow-lg p-8">
            <div className="text-center mb-8">
              {result.passed ? (
                <CheckCircle className="mx-auto text-green-500 mb-4" size={64} />
              ) : (
                <XCircle className="mx-auto text-red-500 mb-4" size={64} />
              )}
              <h1 className="text-3xl font-bold mb-2">
                {result.passed ? 'Тест пройден!' : 'Тест не пройден'}
              </h1>
              <p className="text-gray-600">
                {result.passed ? 'Поздравляем с успешной сдачей!' : 'Попробуйте еще раз'}
              </p>
            </div>

            <div className="grid grid-cols-2 gap-6 mb-8">
              <div className="bg-gray-50 rounded-lg p-4">
                <p className="text-sm text-gray-600 mb-1">Результат</p>
                <p className="text-2xl font-bold text-gray-900">
                  {result.percentage.toFixed(0)}%
                </p>
              </div>
              <div className="bg-gray-50 rounded-lg p-4">
                <p className="text-sm text-gray-600 mb-1">Правильных ответов</p>
                <p className="text-2xl font-bold text-gray-900">
                  {result.correct_answers} / {result.total_questions}
                </p>
              </div>
              <div className="bg-gray-50 rounded-lg p-4">
                <p className="text-sm text-gray-600 mb-1">Время</p>
                <p className="text-2xl font-bold text-gray-900">
                  {formatTime(result.time_spent_seconds)}
                </p>
              </div>
              <div className="bg-gray-50 rounded-lg p-4">
                <p className="text-sm text-gray-600 mb-1">Проходной балл</p>
                <p className="text-2xl font-bold text-gray-900">
                  {test.passing_score}%
                </p>
              </div>
            </div>

            <div className="flex gap-4">
              <button
                onClick={() => router.push('/student/courses')}
                className="flex-1 px-6 py-3 bg-gray-200 text-gray-800 rounded-md hover:bg-gray-300"
              >
                К курсам
              </button>
              <button
                onClick={() => window.location.reload()}
                className="flex-1 px-6 py-3 bg-primary-600 text-white rounded-md hover:bg-primary-700"
              >
                Пройти снова
              </button>
            </div>
          </div>
        </div>
      </Layout>
    );
  }

  return (
    <Layout>
      <div className="max-w-4xl mx-auto">
        <div className="bg-white rounded-lg shadow-sm p-6 mb-6">
          <div className="flex items-center justify-between">
            <div>
              <h1 className="text-2xl font-bold text-gray-900">{test.title}</h1>
              <p className="text-gray-600 mt-1">
                {test.questions.length} вопросов • Проходной балл: {test.passing_score}%
              </p>
            </div>
            <div className="flex items-center gap-2 text-lg font-semibold">
              <Clock className={timeLeft < 300 ? 'text-red-500' : 'text-primary-600'} size={24} />
              <span className={timeLeft < 300 ? 'text-red-500' : 'text-primary-600'}>
                {formatTime(timeLeft)}
              </span>
            </div>
          </div>
        </div>

        <div className="space-y-6">
          {test.questions.map((question, idx) => (
            <div key={question.id} className="bg-white rounded-lg shadow-sm p-6">
              <div className="flex items-start gap-4">
                <div className="flex-shrink-0 w-8 h-8 bg-primary-100 text-primary-600 rounded-full flex items-center justify-center font-semibold">
                  {idx + 1}
                </div>
                <div className="flex-1">
                  <p className="text-lg font-medium text-gray-900 mb-4">
                    {question.question_text}
                  </p>
                  
                  <div className="space-y-3">
                    {question.options.map((option) => {
                      const isSelected = answers[question.id]?.includes(option.key);
                      const inputType = question.question_type === 'multiple' ? 'checkbox' : 'radio';
                      
                      return (
                        <label
                          key={option.key}
                          className={`flex items-start gap-3 p-4 rounded-lg border-2 cursor-pointer transition-colors ${
                            isSelected
                              ? 'border-primary-500 bg-primary-50'
                              : 'border-gray-200 hover:border-gray-300'
                          }`}
                        >
                          <input
                            type={inputType}
                            name={question.id}
                            value={option.key}
                            checked={isSelected}
                            onChange={() => handleAnswerChange(
                              question.id,
                              option.key,
                              question.question_type === 'multiple'
                            )}
                            className="mt-1"
                          />
                          <span className="flex-1 text-gray-700">
                            <strong className="text-primary-600">{option.key}.</strong> {option.text}
                          </span>
                        </label>
                      );
                    })}
                  </div>
                  
                  {question.question_type === 'multiple' && (
                    <p className="mt-3 text-sm text-gray-500 italic">
                      * Можно выбрать несколько вариантов
                    </p>
                  )}
                </div>
              </div>
            </div>
          ))}
        </div>

        <div className="mt-8 bg-white rounded-lg shadow-sm p-6">
          <div className="flex items-center justify-between">
            <div className="text-sm text-gray-600">
              Отвечено: {Object.keys(answers).length} / {test.questions.length}
            </div>
            <button
              onClick={handleSubmit}
              disabled={Object.keys(answers).length !== test.questions.length}
              className="px-8 py-3 bg-primary-600 text-white rounded-md hover:bg-primary-700 disabled:opacity-50 disabled:cursor-not-allowed font-medium"
            >
              Завершить тест
            </button>
          </div>
        </div>
      </div>
    </Layout>
  );
}
EOF

# ==========================================
# METHODIST PAGES
# ==========================================

echo "👨‍🏫 Создаю страницы методиста..."

mkdir -p frontend/src/app/methodist/upload
cat > frontend/src/app/methodist/upload/page.tsx << 'EOF'
'use client';

import { useState } from 'react';
import Layout from '@/components/layout/Layout';
import { uploadApi } from '@/lib/api';
import { Upload, File, CheckCircle, XCircle, Loader } from 'lucide-react';

export default function UploadPage() {
  const [file, setFile] = useState<File | null>(null);
  const [uploading, setUploading] = useState(false);
  const [taskId, setTaskId] = useState<string | null>(null);
  const [status, setStatus] = useState<any>(null);

  const handleFileChange = (e: React.ChangeEvent<HTMLInputElement>) => {
    if (e.target.files && e.target.files[0]) {
      setFile(e.target.files[0]);
      setStatus(null);
      setTaskId(null);
    }
  };

  const handleUpload = async () => {
    if (!file) return;

    setUploading(true);
    try {
      const { data } = await uploadApi.docx(file);
      setTaskId(data.task_id);
      checkTaskStatus(data.task_id);
    } catch (error: any) {
      setStatus({
        state: 'FAILURE',
        error: error.response?.data?.detail || 'Ошибка загрузки'
      });
      setUploading(false);
    }
  };

  const checkTaskStatus = async (id: string) => {
    try {
      const { data } = await uploadApi.taskStatus(id);
      setStatus(data);

      if (data.state === 'PENDING' || data.state === 'PROGRESS') {
        setTimeout(() => checkTaskStatus(id), 2000);
      } else {
        setUploading(false);
      }
    } catch (error) {
      setUploading(false);
    }
  };

  return (
    <Layout>
      <div className="max-w-3xl mx-auto space-y-6">
        <div>
          <h1 className="text-3xl font-bold text-gray-900">Загрузка тестов</h1>
          <p className="mt-2 text-gray-600">
            Загрузите DOCX файл с тестами для автоматической обработки
          </p>
        </div>

        <div className="bg-white rounded-lg shadow-sm p-8">
          <div className="space-y-6">
            <div className="border-2 border-dashed border-gray-300 rounded-lg p-12 text-center hover:border-primary-500 transition-colors">
              <Upload className="mx-auto text-gray-400 mb-4" size={48} />
              <label className="cursor-pointer">
                <span className="text-primary-600 hover:text-primary-700 font-medium">
                  Выберите файл
                </span>
                <input
                  type="file"
                  accept=".docx"
                  onChange={handleFileChange}
                  className="hidden"
                />
              </label>
              <p className="text-sm text-gray-500 mt-2">
                или перетащите DOCX файл сюда
              </p>
            </div>

            {file && (
              <div className="flex items-center gap-3 p-4 bg-gray-50 rounded-lg">
                <File className="text-primary-600" size={24} />
                <div className="flex-1">
                  <p className="font-medium text-gray-900">{file.name}</p>
                  <p className="text-sm text-gray-500">
                    {(file.size / 1024).toFixed(2)} KB
                  </p>
                </div>
              </div>
            )}

            <button
              onClick={handleUpload}
              disabled={!file || uploading}
              className="w-full px-6 py-3 bg-primary-600 text-white rounded-md hover:bg-primary-700 disabled:opacity-50 disabled:cursor-not-allowed font-medium flex items-center justify-center gap-2"
            >
              {uploading ? (
                <>
                  <Loader className="animate-spin" size={20} />
                  Обработка...
                </>
              ) : (
                <>
                  <Upload size={20} />
                  Загрузить и обработать
                </>
              )}
            </button>
          </div>
        </div>

        {status && (
          <div className="bg-white rounded-lg shadow-sm p-6">
            <h3 className="text-lg font-semibold mb-4">Статус обработки</h3>
            
            {status.state === 'SUCCESS' && (
              <div className="flex items-start gap-3 p-4 bg-green-50 border border-green-200 rounded-lg">
                <CheckCircle className="text-green-600 flex-shrink-0 mt-0.5" size={24} />
                <div>
                  <p className="font-medium text-green-900 mb-1">
                    Файл успешно обработан!
                  </p>
                  <p className="text-sm text-green-700">
                    Создан тест: {status.result.topic}
                  </p>
                  <p className="text-sm text-green-700">
                    Вопросов: {status.result.questions_count}
                  </p>
                </div>
              </div>
            )}

            {status.state === 'FAILURE' && (
              <div className="flex items-start gap-3 p-4 bg-red-50 border border-red-200 rounded-lg">
                <XCircle className="text-red-600 flex-shrink-0 mt-0.5" size={24} />
                <div>
                  <p className="font-medium text-red-900 mb-1">
                    Ошибка обработки
                  </p>
                  <p className="text-sm text-red-700">
                    {status.error || 'Неизвестная ошибка'}
                  </p>
                </div>
              </div>
            )}

            {(status.state === 'PENDING' || status.state === 'PROGRESS') && (
              <div className="flex items-center gap-3 p-4 bg-blue-50 border border-blue-200 rounded-lg">
                <Loader className="animate-spin text-blue-600" size={24} />
                <div>
                  <p className="font-medium text-blue-900">
                    Обработка файла...
                  </p>
                  <p className="text-sm text-blue-700">
                    {status.status || 'Подождите, это может занять некоторое время'}
                  </p>
                </div>
              </div>
            )}
          </div>
        )}

        <div className="bg-blue-50 border border-blue-200 rounded-lg p-6">
          <h3 className="font-semibold text-blue-900 mb-2">
            Требования к файлу:
          </h3>
          <ul className="space-y-1 text-sm text-blue-800">
            <li>• Формат: .docx</li>
            <li>• Размер: до 50 МБ</li>
            <li>• Структура: нумерованные вопросы с вариантами A-H</li>
            <li>• Правильный ответ помечается символом * или словом "дұрыс"</li>
            <li>• Первая строка должна содержать тему теста</li>
          </ul>
        </div>
      </div>
    </Layout>
  );
}
EOF

# ==========================================
# ADMIN PAGES
# ==========================================

echo "👨‍💼 Создаю страницы админа..."

mkdir -p frontend/src/app/admin/users
cat >> frontend/src/app/admin/users/page.tsx << 'EOF'
ставлен!');
      loadData();
    } catch (error) {
      console.error('Error granting access:', error);
      alert('Ошибка при предоставлении доступа');
    }
  };

  const handleRevokeAccess = async (userId: string, courseId: string) => {
    try {
      await adminApi.revokeAccess(userId, courseId);
      alert('Доступ отозван!');
      loadData();
    } catch (error) {
      console.error('Error revoking access:', error);
      alert('Ошибка при отзыве доступа');
    }
  };

  const getRoleBadge = (role: string) => {
    const badges = {
      admin: 'bg-red-100 text-red-800',
      methodist: 'bg-blue-100 text-blue-800',
      student: 'bg-green-100 text-green-800'
    };
    return badges[role as keyof typeof badges] || 'bg-gray-100 text-gray-800';
  };

  const getRoleLabel = (role: string) => {
    const labels = {
      admin: 'Администратор',
      methodist: 'Методист',
      student: 'Студент'
    };
    return labels[role as keyof typeof labels] || role;
  };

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
            <h1 className="text-3xl font-bold text-gray-900">Управление пользователями</h1>
            <p className="mt-2 text-gray-600">
              Всего пользователей: {users.length}
            </p>
          </div>
        </div>

        <div className="bg-white rounded-lg shadow-sm overflow-hidden">
          <table className="min-w-full divide-y divide-gray-200">
            <thead className="bg-gray-50">
              <tr>
                <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
                  Пользователь
                </th>
                <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
                  Email
                </th>
                <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
                  Роль
                </th>
                <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
                  Статус
                </th>
                <th className="px-6 py-3 text-left text-xs font-medium text-gray-500 uppercase tracking-wider">
                  Действия
                </th>
              </tr>
            </thead>
            <tbody className="bg-white divide-y divide-gray-200">
              {users.map((user) => (
                <tr key={user.id} className="hover:bg-gray-50">
                  <td className="px-6 py-4 whitespace-nowrap">
                    <div className="flex items-center">
                      <div className="flex-shrink-0 h-10 w-10 bg-primary-100 rounded-full flex items-center justify-center">
                        <Users className="text-primary-600" size={20} />
                      </div>
                      <div className="ml-4">
                        <div className="text-sm font-medium text-gray-900">
                          {user.full_name}
                        </div>
                      </div>
                    </div>
                  </td>
                  <td className="px-6 py-4 whitespace-nowrap">
                    <div className="text-sm text-gray-900">{user.email}</div>
                  </td>
                  <td className="px-6 py-4 whitespace-nowrap">
                    <span className={`px-3 py-1 inline-flex text-xs leading-5 font-semibold rounded-full ${getRoleBadge(user.role)}`}>
                      {getRoleLabel(user.role)}
                    </span>
                  </td>
                  <td className="px-6 py-4 whitespace-nowrap">
                    <span className={`px-3 py-1 inline-flex text-xs leading-5 font-semibold rounded-full ${
                      user.is_active ? 'bg-green-100 text-green-800' : 'bg-red-100 text-red-800'
                    }`}>
                      {user.is_active ? 'Активен' : 'Неактивен'}
                    </span>
                  </td>
                  <td className="px-6 py-4 whitespace-nowrap text-sm font-medium">
                    <button
                      onClick={() => {
                        setSelectedUser(user);
                        setShowAccessModal(true);
                      }}
                      className="text-primary-600 hover:text-primary-900 flex items-center gap-2"
                    >
                      <BookOpen size={16} />
                      Управление доступом
                    </button>
                  </td>
                </tr>
              ))}
            </tbody>
          </table>
        </div>
      </div>

      {/* Modal for managing access */}
      {showAccessModal && selectedUser && (
        <div className="fixed inset-0 bg-black bg-opacity-50 flex items-center justify-center p-4 z-50">
          <div className="bg-white rounded-lg max-w-2xl w-full max-h-[80vh] overflow-auto">
            <div className="p-6 border-b">
              <h3 className="text-xl font-semibold">
                Управление доступом: {selectedUser.full_name}
              </h3>
            </div>
            
            <div className="p-6 space-y-4">
              {courses.map((course) => (
                <div key={course.id} className="flex items-center justify-between p-4 border rounded-lg">
                  <div className="flex-1">
                    <p className="font-medium text-gray-900">{course.title}</p>
                    <p className="text-sm text-gray-500">{course.code}</p>
                  </div>
                  <div className="flex gap-2">
                    <button
                      onClick={() => handleGrantAccess(selectedUser.id, course.id)}
                      className="px-4 py-2 bg-green-600 text-white rounded-md hover:bg-green-700 flex items-center gap-2"
                    >
                      <Unlock size={16} />
                      Разрешить
                    </button>
                    <button
                      onClick={() => handleRevokeAccess(selectedUser.id, course.id)}
                      className="px-4 py-2 bg-red-600 text-white rounded-md hover:bg-red-700 flex items-center gap-2"
                    >
                      <Lock size={16} />
                      Запретить
                    </button>
                  </div>
                </div>
              ))}
            </div>
            
            <div className="p-6 border-t flex justify-end">
              <button
                onClick={() => {
                  setShowAccessModal(false);
                  setSelectedUser(null);
                }}
                className="px-6 py-2 bg-gray-200 text-gray-800 rounded-md hover:bg-gray-300"
              >
                Закрыть
              </button>
            </div>
          </div>
        </div>
      )}
    </Layout>
  );
}
EOF

# Admin courses page
mkdir -p frontend/src/app/admin/courses
cat > frontend/src/app/admin/courses/page.tsx << 'EOF'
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
EOF

# ==========================================
# ФИНАЛЬНЫЕ ФАЙЛЫ И СКРИПТЫ
# ==========================================

echo "🔧 Создаю финальные конфигурационные файлы..."

# .env example
cat > backend/.env.example << 'EOF'
DATABASE_URL=postgresql://samga:samga_secret_2025@postgres:5432/samga_education
REDIS_URL=redis://:redis_secret_2025@redis:6379/0
SECRET_KEY=samga_super_secret_key_2025_change_in_production
ALGORITHM=HS256
ACCESS_TOKEN_EXPIRE_MINUTES=30
EOF

# Frontend .env
cat > frontend/.env.local << 'EOF'
NEXT_PUBLIC_API_URL=http://localhost:8000
EOF

# Create .gitkeep files
touch backend/uploads/docx/.gitkeep
touch backend/uploads/temp/.gitkeep

# Create init data script
cat > backend/app/scripts/init_data.py << 'EOF'
import asyncio
import json
from pathlib import Path
from sqlalchemy import select
from app.db.session import AsyncSessionLocal
from app.models.major import Major
from app.models.course import Course, CourseType

async def init_sample_data():
    """Инициализация тестовых данных из sorted_pairs.json"""
    
    # Путь к файлу с данными
    data_file = Path(__file__).parent.parent.parent.parent / "platform_data" / "sorted_pairs.json"
    
    if not data_file.exists():
        print("⚠️  Файл sorted_pairs.json не найден, пропускаем инициализацию")
        return
    
    with open(data_file, 'r', encoding='utf-8') as f:
        sorted_pairs = json.load(f)
    
    async with AsyncSessionLocal() as db:
        # Создаем специальности
        print("📚 Создание специальностей...")
        for code, data in sorted_pairs.items():
            # Проверяем существует ли
            result = await db.execute(select(Major).where(Major.code == code))
            if result.scalar_one_or_none():
                continue
            
            major = Major(
                code=code,
                title_kk=data.get("title", f"Специальность {code}"),
                title_ru=data.get("title_ru"),
                categories=data.get("categories", []),
                is_active=True
            )
            db.add(major)
        
        await db.commit()
        print(f"✅ Создано специальностей: {len(sorted_pairs)}")
        
        # Создаем базовые курсы для M120 и M122
        print("📖 Создание курсов для M120 и M122...")
        
        # M120 - Маркшейдерлік іс
        m120_data = sorted_pairs.get("M120")
        if m120_data:
            for idx, category in enumerate(m120_data["categories"], 1):
                course_code = f"M120_PROFILE_{idx}"
                result = await db.execute(select(Course).where(Course.code == course_code))
                if not result.scalar_one_or_none():
                    course = Course(
                        code=course_code,
                        title=category,
                        course_type=CourseType.PROFILE,
                        major_code="M120",
                        price=35000,
                        is_active=True
                    )
                    db.add(course)
        
        # M122 - Сәулет
        m122_data = sorted_pairs.get("M122")
        if m122_data:
            for idx, category in enumerate(m122_data["categories"], 1):
                course_code = f"M122_PROFILE_{idx}"
                result = await db.execute(select(Course).where(Course.code == course_code))
                if not result.scalar_one_or_none():
                    course = Course(
                        code=course_code,
                        title=category,
                        course_type=CourseType.PROFILE,
                        major_code="M122",
                        price=35000,
                        is_active=True
                    )
                    db.add(course)
        
        await db.commit()
        print("✅ Курсы созданы")

if __name__ == "__main__":
    asyncio.run(init_sample_data())
EOF

# Startup script
cat > start.sh << 'EOF'
#!/bin/bash
# Samga Education Platform - Startup Script

echo "🎓 Запуск Samga Education Platform..."
echo ""

# Проверка Docker
if ! command -v docker &> /dev/null; then
    echo "❌ Docker не установлен!"
    echo "   Установите Docker: https://docs.docker.com/get-docker/"
    exit 1
fi

if ! command -v docker-compose &> /dev/null; then
    echo "❌ Docker Compose не установлен!"
    echo "   Установите Docker Compose: https://docs.docker.com/compose/install/"
    exit 1
fi

echo "✅ Docker установлен"
echo ""

# Создаем .env файл если его нет
if [ ! -f backend/.env ]; then
    echo "📝 Создание .env файла..."
    cp backend/.env.example backend/.env
fi

# Запуск контейнеров
echo "🚀 Запуск контейнеров..."
docker-compose up -d --build

# Ждем запуска БД
echo "⏳ Ожидание запуска базы данных..."
sleep 10

# Создание пользователей
echo "👥 Создание тестовых пользователей..."
docker-compose exec -T backend python -m app.scripts.create_superuser

# Инициализация данных
echo "📚 Инициализация тестовых данных..."
docker-compose exec -T backend python -m app.scripts.init_data

echo ""
echo "✅ Платформа успешно запущена!"
echo ""
echo "📍 Доступ к приложению:"
echo "   🌐 Frontend: http://localhost:3000"
echo "   🔧 Backend API: http://localhost:8000"
echo "   📖 API Docs: http://localhost:8000/docs"
echo ""
echo "👤 Тестовые пользователи:"
echo "   🔴 Admin: admin@samga.kz / admin123"
echo "   🔵 Методист: methodist@samga.kz / method123"
echo "   🟢 Студент: student@samga.kz / student123"
echo ""
echo "📊 Просмотр логов:"
echo "   docker-compose logs -f"
echo ""
echo "🛑 Остановка:"
echo "   docker-compose down"
echo ""
EOF

chmod +x start.sh

# Stop script
cat > stop.sh << 'EOF'
#!/bin/bash
# Остановка платформы

echo "🛑 Остановка Samga Education Platform..."
docker-compose down

echo "✅ Платформа остановлена"
EOF

chmod +x stop.sh

# Clean script
cat > clean.sh << 'EOF'
#!/bin/bash
# Полная очистка (включая volumes)

echo "⚠️  ВНИМАНИЕ: Это удалит ВСЕ данные!"
read -p "Продолжить? (y/n) " -n 1 -r
echo

if [[ $REPLY =~ ^[Yy]$ ]]; then
    echo "🧹 Очистка..."
    docker-compose down -v
    rm -rf backend/uploads/docx/*
    rm -rf backend/uploads/temp/*
    echo "✅ Очистка завершена"
fi
EOF

chmod +x clean.sh

# Development guide
cat > DEVELOPMENT.md << 'EOF'
# 🔧 Руководство разработчика

## Быстрый старт

```bash
# Запуск всей платформы
./start.sh

# Остановка
./stop.sh

# Полная очистка
./clean.sh
```

## Работа с отдельными сервисами

### Backend

```bash
# Логи
docker-compose logs -f backend

# Выполнить команду в контейнере
docker-compose exec backend python -m app.scripts.create_superuser

# Миграции
docker-compose exec backend alembic revision --autogenerate -m "описание"
docker-compose exec backend alembic upgrade head

# Тесты
docker-compose exec backend pytest
```

### Frontend

```bash
# Логи
docker-compose logs -f frontend

# Установка пакетов
docker-compose exec frontend npm install package-name

# Пересборка
docker-compose restart frontend
```

### PostgreSQL

```bash
# Подключиться к БД
docker-compose exec postgres psql -U samga -d samga_education

# Бэкап
docker-compose exec postgres pg_dump -U samga samga_education > backup.sql

# Восстановление
cat backup.sql | docker-compose exec -T postgres psql -U samga samga_education
```

### Redis

```bash
# Подключиться к Redis
docker-compose exec redis redis-cli -a redis_secret_2025

# Очистить кэш
docker-compose exec redis redis-cli -a redis_secret_2025 FLUSHALL
```

## Структура проекта

```
samga-platform/
├── backend/           # FastAPI приложение
│   ├── app/
│   │   ├── api/      # API endpoints
│   │   ├── core/     # Конфигурация, безопасность
│   │   ├── db/       # База данных
│   │   ├── models/   # SQLAlchemy модели
│   │   ├── schemas/  # Pydantic схемы
│   │   ├── services/ # Бизнес-логика
│   │   └── scripts/  # Утилиты
│   └── uploads/      # Загруженные файлы
├── frontend/         # Next.js приложение
│   └── src/
│       ├── app/      # Страницы (App Router)
│       ├── components/ # React компоненты
│       ├── lib/      # API клиент, утилиты
│       └── types/    # TypeScript типы
└── docker/           # Docker конфигурации
```

## Добавление новых фич

### 1. Новая модель БД

```python
# backend/app/models/new_model.py
from sqlalchemy import Column, String
from app.db.base import Base

class NewModel(Base):
    __tablename__ = "new_models"
    id = Column(String, primary_key=True)
    name = Column(String)
```

```bash
# Создать миграцию
docker-compose exec backend alembic revision --autogenerate -m "add new_model"
docker-compose exec backend alembic upgrade head
```

### 2. Новый API endpoint

```python
# backend/app/api/v1/endpoints/new_endpoint.py
from fastapi import APIRouter

router = APIRouter()

@router.get("/")
async def list_items():
    return {"items": []}
```

Добавить в `backend/app/api/v1/__init__.py`:
```python
from app.api.v1.endpoints import new_endpoint
api_router.include_router(new_endpoint.router, prefix="/new", tags=["new"])
```

### 3. Новая страница

```tsx
// frontend/src/app/new-page/page.tsx
'use client';
import Layout from '@/components/layout/Layout';

export default function NewPage() {
  return (
    <Layout>
      <h1>New Page</h1>
    </Layout>
  );
}
```

## Безопасность

### Защита от SQL injection
- ✅ Используем SQLAlchemy ORM
- ✅ Параметризованные запросы

### Защита ответов
- ✅ Правильные ответы не отправляются клиенту
- ✅ JWT токены для аутентификации
- ✅ CORS настроен

### Кэширование
- ✅ Redis для кэширования тестов
- ✅ Celery для фоновых задач

## Production Checklist

- [ ] Изменить SECRET_KEY в .env
- [ ] Изменить пароли БД и Redis
- [ ] Настроить HTTPS (Let's Encrypt)
- [ ] Включить rate limiting
- [ ] Настроить бэкапы БД
- [ ] Настроить мониторинг (Sentry)
- [ ] Оптимизировать Next.js build
- [ ] Настроить CDN для статики

## Troubleshooting

### Порты заняты
```bash
# Проверить что использует порт
lsof -i :3000
lsof -i :8000

# Или изменить порты в docker-compose.yml
```

### База данных не запускается
```bash
# Удалить volume и пересоздать
docker-compose down -v
docker-compose up -d
```

### Frontend не обновляется
```bash
# Очистить кэш Next.js
docker-compose exec frontend rm -rf .next
docker-compose restart frontend
```
EOF

# Final README update
cat >> README.md << 'EOF'

## 🎯 Быстрый старт (One-liner)

```bash
./start.sh
```

Затем откройте http://localhost:3000 и войдите как:
- **Admin**: admin@samga.kz / admin123
- **Методист**: methodist@samga.kz / method123  
- **Студент**: student@samga.kz / student123

## 📸 Скриншоты функционала

### Студент
- Выбор специальности из 153 доступных
- Просмотр курсов M120 и M122
- Прохождение тестов с таймером
- Защищённые ответы (не видны в DevTools)

### Методист
- Загрузка DOCX файлов
- Автоматический парсинг тестов
- Отслеживание статуса обработки

### Админ
- Управление пользователями
- Предоставление/отзыв доступа к курсам
- Просмотр всех курсов

## 🔒 Безопасность

- ✅ JWT аутентификация
- ✅ Роли: admin, methodist, student
- ✅ Правильные ответы не отправляются клиенту
- ✅ Redis кэширование для производительности
- ✅ Celery для фоновой обработки файлов
- ✅ Nginx reverse proxy

## 📦 Технологии

**Frontend:**
- Next.js 14 (App Router)
- TypeScript
- Tailwind CSS
- Zustand (state management)
- Axios

**Backend:**
- FastAPI
- SQLAlchemy (async)
- PostgreSQL 15
- Redis 7
- Celery
- Python-docx (парсинг)
- Alembic (миграции)

**DevOps:**
- Docker & Docker Compose
- Nginx (reverse proxy)

## 📊 Архитектура

```
┌─────────────┐     ┌─────────────┐     ┌──────────────┐
│   Nginx     │────▶│  Next.js    │────▶│   FastAPI    │
│  (Port 80)  │     │ (Port 3000) │     │  (Port 8000) │
└─────────────┘     └─────────────┘     └──────┬───────┘
                                               │
                    ┌──────────────────────────┼────────────┐
                    │                          │            │
              ┌─────▼──────┐          ┌───────▼──────┐ ┌──▼────┐
              │ PostgreSQL │          │    Redis     │ │Celery │
              │ (Port 5432)│          │ (Port 6379)  │ │Worker │
              └────────────┘          └──────────────┘ └───────┘
```

## 🗂 Структура базы данных

### Основные таблицы:
- **users** - Пользователи системы
- **majors** - Специальности (M001-M153)
- **courses** - Курсы (English, ТГО, Профильные)
- **chapters** - Главы курсов
- **tests** - Тесты
- **questions** - Вопросы с вариантами
- **test_attempts** - Попытки прохождения тестов
- **user_access** - Права доступа к курсам

### Связи:
```
Major (1) ──▶ (N) Course
Course (1) ──▶ (N) Chapter
Chapter (1) ──▶ (N) Test
Test (1) ──▶ (N) Question
User (1) ──▶ (N) TestAttempt
User (N) ──▶ (N) Course (через UserAccess)
```

## 🎓 Бизнес-логика

### Структура экзамена в магистратуру КЗ:

**Блок 1: Английский язык** (40 вопросов)
**Блок 2: ТГО** (40 вопросов) 
**Блок 3: Профильные предметы** (2 × 60 = 120 вопросов)

**Итого:** 200 вопросов, ~3 часа

### Доступные специальности:
- ✅ M120 - Маркшейдерлік іс (Геодезия + Маркшейдерия)
- ✅ M122 - Сәулет (Архитектура)
- ⏳ M001-M153 - Полный список в sorted_pairs.json

## 🔄 Workflow

### Методист загружает тест:
1. Методист заходит в систему
2. Загружает DOCX файл через форму
3. Celery в фоне парсит файл
4. Создаются Test и Questions в БД
5. Методист получает уведомление о результате

### Студент проходит тест:
1. Выбирает специальность (например M120)
2. Видит доступные курсы (при наличии доступа)
3. Начинает тест (вопросы без правильных ответов)
4. Таймер отсчитывает время
5. Отправляет ответы на сервер
6. Сервер проверяет и возвращает результат
7. Результат сохраняется в test_attempts

### Админ управляет доступом:
1. Видит всех пользователей
2. Для каждого может grant/revoke доступ к курсам
3. Создает новые курсы
4. Управляет специальностями

## 📝 Формат DOCX файла

```
1-тақырып. Геодезияда қабылданған биіктік. 120 сұрақ

1. Геодезияда координаталар жүйесі нені білдіреді?
A) Жердің радиусын өлшеу әдісі
B) Спутниктердің қозғалысын бақылау  
C) Жер бетіндегі нүктелердің кеңістіктік орнын санмен сипаттау жүйесі *
D) Жер сілкінісін болжау
E) Атмосфера қысымын анықтау

2. Следующий вопрос...
```

**Правила:**
- Первая строка = тема теста
- Вопросы нумерованы: 1. 2. 3. и т.д.
- Варианты: A) B) C) D) E) F) G) H)
- Правильный ответ помечен `*` или словом "дұрыс"

## 🚀 Команды разработки

```bash
# Запуск
./start.sh

# Остановка
./stop.sh

# Полная очистка (удаляет все данные!)
./clean.sh

# Логи всех сервисов
docker-compose logs -f

# Логи конкретного сервиса
docker-compose logs -f backend
docker-compose logs -f frontend

# Перезапуск сервиса
docker-compose restart backend

# Выполнить команду в контейнере
docker-compose exec backend python -m app.scripts.create_superuser

# Подключиться к БД
docker-compose exec postgres psql -U samga -d samga_education

# Redis CLI
docker-compose exec redis redis-cli -a redis_secret_2025

# Миграции БД
docker-compose exec backend alembic revision --autogenerate -m "описание"
docker-compose exec backend alembic upgrade head
```

## 🧪 Тестирование

### Вручную:
1. Зайти как студент → выбрать специальность → начать тест
2. Проверить что правильные ответы не видны в Network tab
3. Пройти тест → проверить результат
4. Зайти как методист → загрузить DOCX
5. Зайти как админ → предоставить доступ студенту

### API тестирование:
Откройте http://localhost:8000/docs для Swagger UI

## 🔐 Безопасность в production

### Обязательно изменить:

**Backend (.env):**
```bash
SECRET_KEY=ваш_супер_секретный_ключ_2025
DATABASE_URL=postgresql://user:password@host:5432/db
REDIS_URL=redis://:password@host:6379/0
```

**Docker Compose:**
```yaml
postgres:
  environment:
    POSTGRES_PASSWORD: сложный_пароль

redis:
  command: redis-server --requirepass сложный_пароль
```

### Настроить HTTPS:
```bash
# Получить SSL сертификат (Let's Encrypt)
sudo certbot --nginx -d samga.kz
```

### Rate Limiting:
```python
# backend/app/main.py
from slowapi import Limiter
limiter = Limiter(key_func=get_remote_address)
app.state.limiter = limiter
```

## 📈 Мониторинг

### Prometheus + Grafana:
```yaml
# Добавить в docker-compose.yml
prometheus:
  image: prom/prometheus
  ports:
    - "9090:9090"

grafana:
  image: grafana/grafana
  ports:
    - "3001:3000"
```

### Sentry (error tracking):
```python
import sentry_sdk
sentry_sdk.init(dsn="your-dsn")
```

## 🎯 Roadmap

### MVP (Готово ✅)
- [x] Аутентификация и роли
- [x] CRUD для специальностей и курсов
- [x] Прохождение тестов студентами
- [x] Загрузка и парсинг DOCX
- [x] Управление доступом админом
- [x] Защита ответов

### Version 1.1 (Следующий этап)
- [ ] Статистика для студентов (история попыток)
- [ ] Видео-уроки в курсах
- [ ] Пояснения к вопросам
- [ ] Режим "Пробный экзамен" (200 вопросов)
- [ ] Экспорт результатов в Excel
- [ ] Email уведомления
- [ ] Оплата через Kaspi/CloudPayments

### Version 2.0 (Долгосрочные цели)
- [ ] Мобильное приложение (React Native)
- [ ] AI-помощник для вопросов
- [ ] Геймификация (достижения, рейтинг)
- [ ] Форум для студентов
- [ ] Вебинары и live-трансляции
- [ ] Интеграция с Telegram Bot

## 🤝 Контрибуция

1. Fork проекта
2. Создайте feature branch (`git checkout -b feature/AmazingFeature`)
3. Commit изменения (`git commit -m 'Add some AmazingFeature'`)
4. Push в branch (`git push origin feature/AmazingFeature`)
5. Откройте Pull Request

## 📄 Лицензия

MIT License - свободное использование для образовательных целей.

## 👥 Команда

**Samga Education Team**
- Backend: FastAPI + PostgreSQL
- Frontend: Next.js + TypeScript
- DevOps: Docker + Nginx

## 📞 Поддержка

- **Email:** support@samga.kz
- **Telegram:** @samga_edu
- **Docs:** https://docs.samga.kz

---

**Made with ❤️ in Kazakhstan 🇰🇿**

*Для подготовки будущих магистров*
EOF

# Создаем финальный скрипт быстрой установки
cat > QUICK_INSTALL.sh << 'EOF'
#!/bin/bash
# SAMGA EDUCATION - БЫСТРАЯ УСТАНОВКА
# Просто скопируйте эту команду и вставьте в терминал

echo "╔════════════════════════════════════════════════════════╗"
echo "║                                                        ║"
echo "║         🎓 SAMGA EDUCATION PLATFORM                   ║"
echo "║         Платформа подготовки к магистратуре           ║"
echo "║                                                        ║"
echo "╚════════════════════════════════════════════════════════╝"
echo ""

# Проверка зависимостей
echo "🔍 Проверка зависимостей..."

if ! command -v docker &> /dev/null; then
    echo "❌ Docker не установлен!"
    echo "   macOS: brew install docker"
    echo "   Windows: https://docs.docker.com/desktop/install/windows-install/"
    echo "   Linux: curl -fsSL https://get.docker.com | sh"
    exit 1
fi

if ! command -v docker-compose &> /dev/null; then
    echo "❌ Docker Compose не установлен!"
    exit 1
fi

echo "✅ Все зависимости установлены"
echo ""

# Запуск
echo "🚀 Запуск платформы..."
./start.sh

echo ""
echo "╔════════════════════════════════════════════════════════╗"
echo "║                  ✅ ГОТОВО!                            ║"
echo "╚════════════════════════════════════════════════════════╝"
echo ""
echo "📍 Откройте браузер:"
echo "   🌐 http://localhost:3000"
echo ""
echo "👤 Войдите как:"
echo "   📧 student@samga.kz"
echo "   🔑 student123"
echo ""
echo "📚 Документация: README.md"
echo "🔧 Разработка: DEVELOPMENT.md"
echo ""
EOF

chmod +x QUICK_INSTALL.sh

# Создаем docker-compose override для development
cat > docker-compose.override.yml << 'EOF'
# Development overrides
version: '3.8'

services:
  backend:
    volumes:
      - ./backend:/app
    environment:
      - DEBUG=True
      - RELOAD=True
  
  frontend:
    volumes:
      - ./frontend:/app
      - /app/node_modules
      - /app/.next
    environment:
      - NEXT_PUBLIC_DEV_MODE=true
EOF

# Алембик конфиг для миграций
mkdir -p backend/alembic
cat > backend/alembic/env.py << 'EOF'
from logging.config import fileConfig
from sqlalchemy import engine_from_config, pool
from alembic import context
import asyncio
from sqlalchemy.ext.asyncio import AsyncEngine

from app.core.config import settings
from app.db.base import Base

config = context.config
config.set_main_option('sqlalchemy.url', settings.DATABASE_URL.replace('postgresql://', 'postgresql+asyncpg://'))

if config.config_file_name is not None:
    fileConfig(config.config_file_name)

target_metadata = Base.metadata

def run_migrations_offline() -> None:
    url = config.get_main_option("sqlalchemy.url")
    context.configure(
        url=url,
        target_metadata=target_metadata,
        literal_binds=True,
        dialect_opts={"paramstyle": "named"},
    )

    with context.begin_transaction():
        context.run_migrations()

def do_run_migrations(connection):
    context.configure(connection=connection, target_metadata=target_metadata)
    with context.begin_transaction():
        context.run_migrations()

async def run_migrations_online() -> None:
    connectable = AsyncEngine(
        engine_from_config(
            config.get_section(config.config_ini_section),
            prefix="sqlalchemy.",
            poolclass=pool.NullPool,
            future=True,
        )
    )

    async with connectable.connect() as connection:
        await connection.run_sync(do_run_migrations)

    await connectable.dispose()

if context.is_offline_mode():
    run_migrations_offline()
else:
    asyncio.run(run_migrations_online())
EOF

cat > backend/alembic/script.py.mako << 'EOF'
"""${message}

Revision ID: ${up_revision}
Revises: ${down_revision | comma,n}
Create Date: ${create_date}

"""
from alembic import op
import sqlalchemy as sa
${imports if imports else ""}

revision = ${repr(up_revision)}
down_revision = ${repr(down_revision)}
branch_labels = ${repr(branch_labels)}
depends_on = ${repr(depends_on)}

def upgrade() -> None:
    ${upgrades if upgrades else "pass"}

def downgrade() -> None:
    ${downgrades if downgrades else "pass"}
EOF

# Финальный файл с командами для копирования
cat > INSTALL_COMMANDS.txt << 'EOF'
═══════════════════════════════════════════════════════════════
  🎓 SAMGA EDUCATION PLATFORM - КОМАНДЫ ДЛЯ УСТАНОВКИ
═══════════════════════════════════════════════════════════════

ВНИМАНИЕ: Запускайте команды ПОСЛЕДОВАТЕЛЬНО (одну за другой)!

─────────────────────────────────────────────────────────────
ШАГИ УСТАНОВКИ:
─────────────────────────────────────────────────────────────

1️⃣ СОЗДАТЬ ПРОЕКТ (запустить часть 1):

   Скопируйте и вставьте первый скрипт в Git Bash

2️⃣ СОЗДАТЬ API (запустить часть 2):

   Скопируйте и вставьте второй скрипт

3️⃣ СОЗДАТЬ FRONTEND (запустить часть 3):

   Скопируйте и вставьте третий скрипт

4️⃣ ЗАВЕРШИТЬ УСТАНОВКУ (запустить часть 4):

   Скопируйте и вставьте четвертый скрипт

5️⃣ ЗАПУСТИТЬ ПЛАТФОРМУ:

   cd samga-platform
   ./start.sh

─────────────────────────────────────────────────────────────
ПОСЛЕ ЗАПУСКА:
─────────────────────────────────────────────────────────────

✅ Откройте браузер: http://localhost:3000

✅ Войдите с тестовым аккаунтом:
   📧 Email: student@samga.kz
   🔑 Пароль: student123

✅ Другие пользователи:
   - admin@samga.kz / admin123 (администратор)
   - methodist@samga.kz / method123 (методист)

─────────────────────────────────────────────────────────────
ПОЛЕЗНЫЕ КОМАНДЫ:
─────────────────────────────────────────────────────────────

# Просмотр логов
docker-compose logs -f

# Остановка
docker-compose down

# Перезапуск
docker-compose restart

# Полная очистка
docker-compose down -v

─────────────────────────────────────────────────────────────
СТРУКТУРА ПРОЕКТА:
─────────────────────────────────────────────────────────────

samga-platform/
├── backend/         # FastAPI + PostgreSQL + Redis
├── frontend/        # Next.js + TypeScript + Tailwind
├── docker/          # Конфигурации Docker
├── start.sh         # Скрипт запуска
├── stop.sh          # Скрипт остановки
└── README.md        # Документация

─────────────────────────────────────────────────────────────
ТЕХНОЛОГИИ:
─────────────────────────────────────────────────────────────

Frontend: Next.js 14, TypeScript, Tailwind CSS
Backend: FastAPI, PostgreSQL, Redis, Celery
DevOps: Docker, Docker Compose, Nginx

═══════════════════════════════════════════════════════════════
  🚀 Успешной установки!
═══════════════════════════════════════════════════════════════
EOF

# Создаем финальный скрипт проверки
cat > check_installation.sh << 'EOF'
#!/bin/bash
# Проверка установки

echo "🔍 Проверка установки Samga Platform..."
echo ""

errors=0

# Проверка структуры
echo "📁 Проверка структуры файлов..."
required_files=(
    "docker-compose.yml"
    "backend/Dockerfile"
    "backend/requirements.txt"
    "backend/app/main.py"
    "frontend/Dockerfile"
    "frontend/package.json"
    "frontend/src/app/layout.tsx"
    "start.sh"
    "stop.sh"
)

for file in "${required_files[@]}"; do
    if [ ! -f "$file" ]; then
        echo "❌ Отсутствует: $file"
        ((errors++))
    else
        echo "✅ $file"
    fi
done

echo ""
echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"

if [ $errors -eq 0 ]; then
    echo "✅ Все файлы на месте!"
    echo ""
    echo "🚀 Готово к запуску:"
    echo "   ./start.sh"
else
    echo "❌ Найдено ошибок: $errors"
    echo ""
    echo "⚠️  Пожалуйста, запустите все 4 части установки!"
fi

echo "━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━"
EOF

chmod +x check_installation.sh

# Финальное сообщение
cat > FINAL_MESSAGE.txt << 'EOF'
╔════════════════════════════════════════════════════════════════╗
║                                                                ║
║   🎉 ПОЗДРАВЛЯЕМ! УСТАНОВКА ЗАВЕРШЕНА! 🎉                     ║
║                                                                ║
╚════════════════════════════════════════════════════════════════╝

✅ Проект Samga Education Platform успешно создан!

📂 Структура проекта:
   ✓ Backend (FastAPI + PostgreSQL + Redis + Celery)
   ✓ Frontend (Next.js + TypeScript + Tailwind)
   ✓ Docker конфигурации
   ✓ Скрипты запуска

🚀 ЧТО ДЕЛАТЬ ДАЛЬШЕ:

1. Проверить установку:
   ./check_installation.sh

2. Запустить платформу:
   ./start.sh

3. Открыть в браузере:
   http://localhost:3000

4. Войти как студент:
   📧 student@samga.kz
   🔑 student123

═══════════════════════════════════════════════════════════════

📚 ФУНКЦИОНАЛ:

👨‍🎓 СТУДЕНТ:
   • Выбор из 153 специальностей
   • Доступ к курсам M120 и M122
   • Прохождение тестов с таймером
   • Просмотр результатов

👨‍🏫 МЕТОДИСТ:
   • Загрузка DOCX файлов с тестами
   • Автоматический парсинг вопросов
   • Создание тестов в системе

👨‍💼 АДМИНИСТРАТОР:
   • Управление пользователями
   • Предоставление доступа к курсам
   • Управление специальностями

═══════════════════════════════════════════════════════════════

🔐 БЕЗОПАСНОСТЬ:

✓ JWT аутентификация
✓ Роли и права доступа
✓ Правильные ответы скрыты от студента
✓ Redis кэширование
✓ Celery для фоновых задач
✓ Защита от SQL injection

═══════════════════════════════════════════════════════════════

📖 ДОКУМЕНТАЦИЯ:

• README.md - Основная документация
• DEVELOPMENT.md - Руководство разработчика
• INSTALL_COMMANDS.txt - Команды установки

═══════════════════════════════════════════════════════════════

🛠 УПРАВЛЕНИЕ:

Запуск:     ./start.sh
Остановка:  ./stop.sh
Логи:       docker-compose logs -f
Очистка:    ./clean.sh

═══════════════════════════════════════════════════════════════

💡 СОВЕТЫ:

1. Смените SECRET_KEY перед production
2. Используйте HTTPS в production
3. Настройте бэкапы БД
4. Добавьте мониторинг (Sentry)

═══════════════════════════════════════════════════════════════

🎯 ROADMAP:

✅ MVP (Готово)
   - Аутентификация
   - Тесты
   - DOCX парсер
   - Управление доступом

⏳ Версия 1.1
   - Статистика студентов
   - Видео-уроки
   - Пробный экзамен
   - Email уведомления

🚀 Версия 2.0
   - Мобильное приложение
   - AI-помощник
   - Геймификация
   - Telegram Bot

═══════════════════════════════════════════════════════════════

👥 ТЕСТОВЫЕ ПОЛЬЗОВАТЕЛИ:

🔴 Администратор:
   admin@samga.kz / admin123

🔵 Методист:
   methodist@samga.kz / method123

🟢 Студент:
   student@samga.kz / student123

═══════════════════════════════════════════════════════════════

                Made with ❤️ in Kazakhstan 🇰🇿
            Для подготовки будущих магистров

═══════════════════════════════════════════════════════════════
EOF

echo ""
echo "═══════════════════════════════════════════════════════════════"
echo "  ✅ УСТАНОВКА ЗАВЕРШЕНА НА 100%!"
echo "═══════════════════════════════════════════════════════════════"
echo ""
cat FINAL_MESSAGE.txt
echo ""
echo "📋 Проверьте установку:"
echo "   ./check_installation.sh"
echo ""
echo "🚀 Запустите платформу:"
echo "   ./start.sh"
echo ""
echo "═══════════════════════════════════════════════════════════════"