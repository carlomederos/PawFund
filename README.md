<p align="center">
  <img src="PawFund/Assets.xcassets/AppIcon.appiconset/AppIcon.png" width="140" alt="PawFund Icon" />
</p>

<h1 align="center">PawFund</h1>

<p align="center">
  Plataforma de crowdfunding para albergues de animales en México<br/>
  Conecta donantes con albergues que necesitan apoyo
</p>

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

| Perfil | Mapa | Adopciones | Albergue |
|---|---|---|---|
| Foto, estadísticas y menú de actividad | Pins interactivos con callout | Catálogo de perros disponibles | Perfil completo del albergue |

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
- Tarjeta de información al tocar un pin → navega al perfil del albergue
- Mapa integrado en el detalle de campaña con botón **"Abrir en Mapas"**

### Adopciones
- **Catálogo** de perros disponibles en cuadrícula
- **Detalle del perro** con carrusel de fotos, personalidad y albergue
- **Solicitud de adopción** con confirmación en hoja modal

### Perfil de albergue
- Foto de portada, logo, nombre verificado y estadísticas en vivo
- Campañas activas navegables
- Perros en adopción en scroll horizontal
- Mapa de ubicación y datos de contacto
- Toggle de favorito en barra de navegación

### Notificaciones push *(requiere Apple Developer Account)*
- Solicitud de permiso automática al iniciar sesión
- Almacenamiento de APNs token en Supabase
- Edge Function para notificar a donantes cuando el albergue publica una actualización

---

## 🛠 Stack tecnológico

| Capa | Tecnología |
|---|---|
| **UI** | SwiftUI · iOS 26+ |
| **Lenguaje** | Swift 6 (strict concurrency, `@MainActor`) |
| **Backend** | Supabase (PostgreSQL + Auth + Storage + Edge Functions + RLS) |
| **Mapa** | MapKit · CoreLocation · CLGeocoder |
| **Imágenes** | PhotosUI · UIKit (`UIImage` compresión) |
| **BD espacial** | PostGIS `geography(point, 4326)` |
| **Push** | APNs HTTP/2 · Deno Edge Function |

---

## 🗄 Esquema de base de datos

```
shelters        → Albergues verificados (nombre, ciudad, logo, ubicación PostGIS)
users           → Perfil del donante (extiende auth.users de Supabase)
campaigns       → Campañas activas (tipo, meta, monto actual, urgente, deadline)
donations       → Registro de cada donación (monto, tipo, estado, mensaje)
updates         → Actualizaciones de campaña publicadas por el albergue
wishlist        → Lista de objetos que necesita un albergue
dogs            → Perros en adopción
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
│   ├── Campaign.swift              # Campaign, DonationType, CampaignStatus
│   ├── CampaignUpdate.swift        # Actualizaciones de campaña
│   ├── Dog.swift                   # Dog, DogStatus
│   ├── Donation.swift              # Donation, DonationWithCampaign
│   ├── Shelter.swift               # Shelter
│   └── UserProfile.swift           # UserProfile
│
├── Services/
│   ├── AdoptionService.swift       # Fetch perros disponibles
│   ├── AvatarService.swift         # Upload y compresión de foto de perfil
│   ├── CampaignService.swift       # Fetch campañas y actualizaciones
│   ├── DonationService.swift       # Crear y consultar donaciones
│   ├── FavoriteService.swift       # Gestión de favoritos
│   ├── NotificationService.swift   # APNs permission y token
│   ├── ShelterService.swift        # Fetch albergues
│   └── UserService.swift           # Perfil y actualización de usuario
│
├── ViewModels/
│   ├── AuthViewModel.swift
│   ├── CampaignDetailViewModel.swift
│   ├── DonationHistoryViewModel.swift
│   ├── HomeViewModel.swift
│   └── ProfileViewModel.swift
│
├── Views/
│   ├── Auth/
│   │   ├── AuthView.swift          # Login / Registro
│   │   └── SplashView.swift        # Pantalla de carga inicial
│   ├── Adoptions/
│   │   ├── AdoptionsView.swift     # Cuadrícula de perros
│   │   └── DogDetailView.swift     # Detalle del perro
│   ├── Campaign/
│   │   └── CampaignDetailView.swift
│   ├── Donation/
│   │   └── DonationView.swift
│   ├── Map/
│   │   └── MapTabView.swift        # Mapa con pins de albergues
│   ├── Profile/
│   │   ├── DonationHistoryView.swift
│   │   ├── FavoritesView.swift
│   │   ├── ProfileView.swift
│   │   └── SettingsView.swift
│   ├── Shelter/
│   │   └── ShelterDetailView.swift # Perfil completo del albergue
│   └── ViewModifiers.swift
│
├── Supabase/
│   └── SupabaseConfig.swift        # Cliente Supabase
│
├── AppDelegate.swift               # APNs delegate
├── ContentView.swift               # TabView principal
└── PawFundApp.swift                # Entry point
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
   ```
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
   Luego ejecuta `Database/migrations/002_storage_avatars.sql` para agregar las políticas RLS.

5. **Abre el proyecto en Xcode**
   ```bash
   open PawFund.xcodeproj
   ```

6. **Compila y ejecuta** en el simulador iPhone 17 Pro (iOS 26)

---

## 🗺 Roadmap

- [x] Autenticación (login / registro)
- [x] Pantalla de carga sin flash de login
- [x] Home con campañas y filtros
- [x] Detalle de campaña con mapa
- [x] Formulario de donación
- [x] Historial de donaciones
- [x] Favoritos
- [x] Perfil con foto y ajustes
- [x] Mapa interactivo con albergues
- [x] Adopciones — catálogo y detalle de perros
- [x] Perfil de albergue
- [x] Notificaciones push (backend listo)
- [ ] Pagos reales con Stripe Connect
- [ ] Panel web para albergues

---

## 👨‍💻 Autor

**Carlo Mederos** — [@carlomederos](https://github.com/carlomederos)

Proyecto desarrollado como parte del aprendizaje de desarrollo iOS con SwiftUI y Supabase.

---

<p align="center">Hecho con ❤️ para los animales de México 🐶🐱</p>
