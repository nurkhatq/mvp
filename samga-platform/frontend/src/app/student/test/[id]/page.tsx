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
