import axios from 'axios';

const API_URL = process.env.NEXT_PUBLIC_API_URL || 'http://localhost:8000';

export const api = axios.create({
  baseURL: API_URL,
  headers: {
    'Content-Type': 'application/json',
  },
});

// Add token to requests
api.interceptors.request.use((config) => {
  const token = localStorage.getItem('token');
  if (token) {
    config.headers.Authorization = `Bearer ${token}`;
  }
  return config;
});

// Handle auth errors
api.interceptors.response.use(
  (response) => response,
  (error) => {
    if (error.response?.status === 401) {
      localStorage.removeItem('token');
      localStorage.removeItem('user');
      window.location.href = '/auth/login';
    }
    return Promise.reject(error);
  }
);

// Auth API
export const authApi = {
  login: (email: string, password: string) =>
    api.post('/api/v1/auth/login', { email, password }),
  
  register: (data: any) =>
    api.post('/api/v1/auth/register', data),
  
  me: () =>
    api.get('/api/v1/auth/me'),
};

// Majors API
export const majorsApi = {
  list: () =>
    api.get('/api/v1/majors/'),
  
  get: (code: string) =>
    api.get(`/api/v1/majors/${code}`),
};

// Courses API
export const coursesApi = {
  list: (majorCode?: string) =>
    api.get('/api/v1/courses/', { params: { major_code: majorCode } }),
  
  my: () =>
    api.get('/api/v1/courses/my'),
  
  get: (id: string) =>
    api.get(`/api/v1/courses/${id}`),
};

// Tests API
export const testsApi = {
  get: (id: string) =>
    api.get(`/api/v1/tests/${id}`),
  
  submit: (id: string, data: any) =>
    api.post(`/api/v1/tests/${id}/submit`, data),
};

// Upload API
export const uploadApi = {
  docx: (file: File, courseId?: string) => {
    const formData = new FormData();
    formData.append('file', file);
    if (courseId) formData.append('course_id', courseId);
    
    return api.post('/api/v1/upload/docx', formData, {
      headers: { 'Content-Type': 'multipart/form-data' },
    });
  },
  
  taskStatus: (taskId: string) =>
    api.get(`/api/v1/upload/task/${taskId}`),
};

// Admin API
export const adminApi = {
  users: () =>
    api.get('/api/v1/admin/users'),
  
  updateUser: (userId: string, data: any) =>
    api.put(`/api/v1/admin/users/${userId}`, data),
  
  grantAccess: (userId: string, courseId: string) =>
    api.post('/api/v1/admin/access/grant', null, {
      params: { user_id: userId, course_id: courseId }
    }),
  
  revokeAccess: (userId: string, courseId: string) =>
    api.post('/api/v1/admin/access/revoke', null, {
      params: { user_id: userId, course_id: courseId }
    }),
};
