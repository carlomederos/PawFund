-- Agregar columna device_token a la tabla users
-- Ejecutar en Supabase SQL Editor

alter table users
  add column if not exists device_token text;
