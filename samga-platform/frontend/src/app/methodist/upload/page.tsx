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
