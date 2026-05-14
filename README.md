# 🐾 PawFund

> Plataforma de crowdfunding para albergues de animales en México — conecta donantes con albergues que necesitan apoyo.

<p align="center">
  <img src="https://img.shields.io/badge/iOS-26%2B-black?style=for-the-badge&logo=apple" />
  <img src="https://img.shields.io/badge/Swift-6.0-F05138?style=for-the-badge&logo=swift" />
  <img src="https://img.shields.io/badge/SwiftUI-5-0070C9?style=for-the-badge&logo=swift" />
  <img src="https://img.shields.io/badge/Supabase-2.46-3ECF8E?style=for-the-badge&logo=supabase" />
</p>

---

## ✨ Descripción

PawFund es una aplicación iOS que permite a los donantes apoyar económica y materialmente a albergues de animales en México. Inspirada en Kickstarter, los albergues crean campañas específicas (dinero, comida, objetos, atención veterinaria) y los donantes pueden contribuir directamente desde la app.

---

## 📱 Pantallas

| Inicio | Detalle de campaña | Donación |
|---|---|---|
| Lista de campañas activas con filtros por tipo | Información completa, progreso, albergue y mapa | Formulario con montos preestablecidos y mensaje |

| Perfil | Mis donaciones | Favoritos | Mapa |
|---|---|---|---|
| Foto, estadísticas y menú de actividad | Historial detallado por campaña | Albergues guardados | Pins interactivos en mapa |

---

## 🚀 Funcionalidades

### Donantes
- **Registro e inicio de sesión** con correo y contraseña (Supabase Auth)
- **Explorar campañas** activas con filtros por tipo de donación
- **Detalle de campaña** con progreso, descripción, datos del albergue y mapa
- **Donar** con montos preestablecidos ($50 / $100 / $200 / $500 MXN) o monto personalizado
- **Mensaje opcional** y opción de donación anónima
- **Favoritos** — guarda albergues para consultarlos después
- **Historial de donaciones** con monto total y detalle por campaña
- **Foto de perfil** con carga a Supabase Storage (compresión automática 400px / JPEG 75%)
- **Ajustes** — editar nombre y ciudad

### Mapa
- **Mapa interactivo** (MapKit) con pins de albergues verificados
- Geocodificación automática de la dirección de cada albergue
- Tarjeta de información al tocar un pin
- Mapa integrado en el detalle de campaña con botón **"Abrir en Mapas"**

### Albergues *(panel web — próximamente en app)*
- Crear y gestionar campañas
- Publicar actualizaciones con foto
- Gestionar wishlist de objetos necesarios

---

## 🛠 Stack tecnológico

| Capa | Tecnología |
|---|---|
| **UI** | SwiftUI 5 · iOS 26+ |
| **Lenguaje** | Swift 6 (strict concurrency, `@MainActor`) |
| **Backend** | Supabase (PostgreSQL + Auth + Storage + RLS) |
| **Mapa** | MapKit · CoreLocation · CLGeocoder |
| **Imágenes** | PhotosUI · UIKit (`UIImage` compresión) |
| **BD espacial** | PostGIS `geography(point, 4326)` |

---

## 🗄 Esquema de base de datos

```
shelters        → Albergues verificados (nombre, ciudad, logo, ubicación PostGIS)
users           → Perfil del donante (extiende auth.users de Supabase)
campaigns       → Campañas activas (tipo, meta, monto actual, urgente, deadline)
donations       → Registro de cada donación (monto, tipo, estado, mensaje)
updates         → Actualizaciones de campaña publicadas por el albergue
wishlist        → Lista de objetos que necesita un albergue
dogs            → Perros en adopción (Fase 4)
favorites       → Albergues guardados por el donante
```

**Tipos de donación:** `money` · `food` · `wishlist` · `vet`

**Row Level Security (RLS)** habilitado en todas las tablas.  
**Triggers automáticos:** actualización de `current_amount` en campañas y `total_donated` en usuarios al registrar una donación.

---

## 📂 Estructura del proyecto

```
PawFund/
├── Models/
│   ├── Campaign.swift          # Campaign, DonationType, CampaignStatus
│   ├── CampaignUpdate.swift    # Actualizaciones de campaña
│   ├── Donation.swift          # Donation, DonationWithCampaign
│   ├── Shelter.swift           # Shelter
│   └── UserProfile.swift       # UserProfile
│
├── Services/
│   ├── AvatarService.swift     # Upload y compresión de foto de perfil
│   ├── CampaignService.swift   # Fetch campañas y actualizaciones
│   ├── DonationService.swift   # Crear y consultar donaciones
│   ├── FavoriteService.swift   # Gestión de favoritos
│   ├── ShelterService.swift    # Fetch albergues
│   └── UserService.swift       # Perfil y actualización de usuario
│
├── ViewModels/
│   ├── AuthViewModel.swift
│   ├── CampaignDetailViewModel.swift
│   ├── DonationHistoryViewModel.swift
│   ├── HomeViewModel.swift
│   ├── MapViewModel.swift      # (en MapTabView.swift)
│   └── ProfileViewModel.swift
│
├── Views/
│   ├── Auth/
│   │   └── AuthView.swift          # Login / Registro
│   ├── Campaign/
│   │   └── CampaignDetailView.swift # Detalle completo de campaña
│   ├── Donation/
│   │   └── DonationView.swift      # Formulario de donación
│   ├── Map/
│   │   └── MapTabView.swift        # Mapa con pins de albergues
│   ├── Profile/
│   │   ├── DonationHistoryView.swift
│   │   ├── FavoritesView.swift
│   │   ├── ProfileView.swift
│   │   └── SettingsView.swift
│   └── ViewModifiers.swift
│
├── Supabase/
│   └── SupabaseConfig.swift    # Cliente Supabase
│
├── ContentView.swift           # TabView principal
└── PawFundApp.swift            # Entry point
```

---

## ⚙️ Configuración

### Requisitos
- Xcode 26 beta (o versión con soporte iOS 26)
- iOS 26+ en simulador o dispositivo
- Cuenta en [Supabase](https://supabase.com)

### Pasos

1. **Clona el repositorio**
   ```bash
   git clone https://github.com/carlomederos/PawFund.git
   cd PawFund
   ```

2. **Configura Supabase**

   Crea un proyecto en [supabase.com](https://supabase.com) y ejecuta el schema:
   ```bash
   # Desde el SQL Editor de Supabase
   # Copia y ejecuta el contenido de Database/schema.sql
   ```

3. **Agrega tus credenciales**

   Edita `PawFund/Supabase/SupabaseConfig.swift`:
   ```swift
   let supabase = SupabaseClient(
       supabaseURL: URL(string: "https://TU_PROYECTO.supabase.co")!,
       supabaseKey: "sb_publishable_TU_LLAVE"
   )
   ```

4. **Crea el bucket de avatares**

   En Supabase → Storage → New bucket → nombre: `avatars` → Public: ✅

5. **Abre el proyecto en Xcode**
   ```bash
   open PawFund.xcodeproj
   ```

6. **Compila y ejecuta** en el simulador iPhone 17 Pro (iOS 26)

---

## 🗺 Roadmap

- [x] Autenticación (login / registro)
- [x] Home con campañas y filtros
- [x] Detalle de campaña con mapa
- [x] Formulario de donación
- [x] Historial de donaciones
- [x] Favoritos
- [x] Perfil con foto y ajustes
- [x] Mapa interactivo con albergues
- [ ] Pagos reales con Stripe Connect
- [ ] Notificaciones push
- [ ] Adopciones (Fase 4)
- [ ] Panel web para albergues

---

## 👨‍💻 Autor

**Carlo Mederos** — [@carlomederos](https://github.com/carlomederos)

Proyecto desarrollado como parte del aprendizaje de desarrollo iOS con SwiftUI y Supabase.

---

<p align="center">Hecho con ❤️ para los animales de México 🐶🐱</p>
