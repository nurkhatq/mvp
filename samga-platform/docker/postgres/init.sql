-- Create database
SELECT 'CREATE DATABASE samga_education' WHERE NOT EXISTS (SELECT FROM pg_database WHERE datname = 'samga_education')\gexec

-- Switch to database
\c samga_education

-- Create extensions
CREATE EXTENSION IF NOT EXISTS "uuid-ossp";
CREATE EXTENSION IF NOT EXISTS "pgcrypto";

-- Grant permissions
GRANT ALL PRIVILEGES ON DATABASE samga_education TO samga;
