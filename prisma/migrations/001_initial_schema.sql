-- Migración inicial adaptada para Neon PostgreSQL
-- Eliminadas referencias a auth.users de Supabase

-- Create enum for user roles
CREATE TYPE user_role AS ENUM ('citizen', 'admin', 'department_head', 'department_staff');

-- Create enum for incident status
CREATE TYPE incident_status AS ENUM ('pending', 'in_progress', 'resolved', 'rejected');

-- Create enum for incident categories
CREATE TYPE incident_category AS ENUM ('vialidad', 'salud', 'ambiente', 'seguridad', 'alumbrado', 'agua_alcantarillado', 'transporte', 'maltrato_animal', 'basura', 'otros');

-- Create users table (reemplaza auth.users de Supabase)
CREATE TABLE users (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  email TEXT NOT NULL UNIQUE,
  password_hash TEXT NOT NULL,
  email_verified BOOLEAN DEFAULT false,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Create profiles table
CREATE TABLE profiles (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL UNIQUE REFERENCES users(id) ON DELETE CASCADE,
  full_name TEXT NOT NULL,
  phone TEXT,
  role user_role NOT NULL DEFAULT 'citizen',
  department_id UUID,
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Create departments table
CREATE TABLE departments (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL,
  description TEXT,
  head_id UUID REFERENCES profiles(id),
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Create incidents table
CREATE TABLE incidents (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  title TEXT NOT NULL,
  description TEXT NOT NULL,
  category incident_category NOT NULL,
  status incident_status DEFAULT 'pending',
  citizen_id UUID NOT NULL REFERENCES profiles(id),
  assigned_department_id UUID REFERENCES departments(id),
  assigned_staff_id UUID REFERENCES profiles(id),
  latitude DECIMAL(10, 8),
  longitude DECIMAL(11, 8),
  address TEXT,
  evidence_urls TEXT[],
  resolution_description TEXT,
  resolution_evidence_urls TEXT[],
  resolved_at TIMESTAMP WITH TIME ZONE,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Create categories table
CREATE TABLE categories (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  name TEXT NOT NULL UNIQUE,
  description TEXT,
  icon TEXT,
  color TEXT,
  is_active BOOLEAN DEFAULT true,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now(),
  updated_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Create category_department_mapping table
CREATE TABLE category_department_mapping (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  category incident_category NOT NULL,
  department_id UUID NOT NULL REFERENCES departments(id) ON DELETE CASCADE,
  is_primary BOOLEAN DEFAULT false,
  created_at TIMESTAMP WITH TIME ZONE DEFAULT now()
);

-- Add foreign key constraint for department_id in profiles
ALTER TABLE profiles ADD CONSTRAINT fk_profiles_department 
  FOREIGN KEY (department_id) REFERENCES departments(id);

-- Create indexes for better performance
CREATE INDEX idx_profiles_user_id ON profiles(user_id);
CREATE INDEX idx_profiles_department_id ON profiles(department_id);
CREATE INDEX idx_incidents_citizen_id ON incidents(citizen_id);
CREATE INDEX idx_incidents_assigned_department_id ON incidents(assigned_department_id);
CREATE INDEX idx_incidents_status ON incidents(status);
CREATE INDEX idx_incidents_category ON incidents(category);

-- Create function to update timestamps
CREATE OR REPLACE FUNCTION update_updated_at_column()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql;

-- Create triggers for timestamp updates
CREATE TRIGGER update_users_updated_at
  BEFORE UPDATE ON users
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_profiles_updated_at
  BEFORE UPDATE ON profiles
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_departments_updated_at
  BEFORE UPDATE ON departments
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_incidents_updated_at
  BEFORE UPDATE ON incidents
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

CREATE TRIGGER update_categories_updated_at
  BEFORE UPDATE ON categories
  FOR EACH ROW EXECUTE FUNCTION update_updated_at_column();

-- Insert default departments
INSERT INTO departments (name, description) VALUES
('Recursos Humanos', 'Gestión de personal y recursos humanos'),
('Vialidad y Transporte', 'Mantenimiento de calles, señalización y transporte público'),
('Salud Pública', 'Servicios de salud y prevención'),
('Gestión Ambiental', 'Protección del medio ambiente y gestión de residuos'),
('Seguridad Ciudadana', 'Seguridad pública y prevención del delito'),
('Servicios Públicos', 'Alumbrado, agua, alcantarillado y servicios básicos'),
('Bienestar Animal', 'Protección y bienestar de los animales');

-- Insert category mappings
INSERT INTO category_department_mapping (category, department_id, is_primary) 
SELECT 'vialidad', id, true FROM departments WHERE name = 'Vialidad y Transporte';

INSERT INTO category_department_mapping (category, department_id, is_primary) 
SELECT 'salud', id, true FROM departments WHERE name = 'Salud Pública';

INSERT INTO category_department_mapping (category, department_id, is_primary) 
SELECT 'ambiente', id, true FROM departments WHERE name = 'Gestión Ambiental';

INSERT INTO category_department_mapping (category, department_id, is_primary) 
SELECT 'seguridad', id, true FROM departments WHERE name = 'Seguridad Ciudadana';

INSERT INTO category_department_mapping (category, department_id, is_primary) 
SELECT 'alumbrado', id, true FROM departments WHERE name = 'Servicios Públicos';

INSERT INTO category_department_mapping (category, department_id, is_primary) 
SELECT 'agua_alcantarillado', id, true FROM departments WHERE name = 'Servicios Públicos';

INSERT INTO category_department_mapping (category, department_id, is_primary) 
SELECT 'transporte', id, true FROM departments WHERE name = 'Vialidad y Transporte';

INSERT INTO category_department_mapping (category, department_id, is_primary) 
SELECT 'maltrato_animal', id, true FROM departments WHERE name = 'Bienestar Animal';

INSERT INTO category_department_mapping (category, department_id, is_primary) 
SELECT 'basura', id, true FROM departments WHERE name = 'Gestión Ambiental';

