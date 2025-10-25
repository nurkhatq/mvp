export interface User {
  id: string;
  email: string;
  full_name: string;
  role: 'admin' | 'methodist' | 'student';
  is_active: boolean;
  is_verified: boolean;
  created_at: string;
}

export interface Major {
  id: string;
  code: string;
  title_kk: string;
  title_ru?: string;
  categories: string[];
  is_active: boolean;
}

export interface Course {
  id: string;
  code: string;
  title: string;
  course_type: 'english' | 'tgo' | 'profile';
  major_code?: string;
  price: number;
  is_active: boolean;
}

export interface Chapter {
  id: string;
  course_id: string;
  title: string;
  order: number;
  video_links: string[];
  is_locked: boolean;
}

export interface QuestionOption {
  key: string;
  text: string;
}

export interface Question {
  id: string;
  question_text: string;
  question_type: 'single' | 'multiple';
  options: QuestionOption[];
  difficulty: string;
  order: number;
}

export interface Test {
  id: string;
  chapter_id: string;
  title: string;
  test_type: 'chapter' | 'practice' | 'exam';
  time_limit_minutes: number;
  passing_score: number;
  questions: Question[];
}

export interface TestResult {
  id: string;
  score: number;
  max_score: number;
  percentage: number;
  passed: boolean;
  time_spent_seconds: number;
  correct_answers: number;
  total_questions: number;
}
