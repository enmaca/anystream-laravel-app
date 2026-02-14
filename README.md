# Uxmal Skeleton App

Laravel 12 skeleton wired to the Uxmal Backoffice UI and Uxmal Backend CBQ packages. It provides a minimal root
route that renders the master layout plus the plumbing to register domain routes and commands/queries.

## What's Included

- **Laravel 12** baseline (PHP 8.2+)
- **Uxmal Backoffice UI** integration (MasterLayout + Vite asset)
- **Domain wiring**: `app/Domains` is scanned for self-registered routes and CBQ handlers
- **Dev middleware**: proxy HTTPS handling + non-production root user fallback
- **Pest** test setup

## 🚀 Quick Start

### Option 1: Docker (Recommended)

```bash
composer create-project uxmaltech/uxmal-skeleton-app laravel-app dev-main --repository='{"type": "vcs", "url": "https://github.com/uxmaltech/skeleton-laravel-app.git"}' --no-cache
cd laravel-app/resources/docker
docker-compose up -d
```

Access the application at: http://localhost:8002

### Option 2: Local Development

```bash
composer create-project uxmaltech/uxmal-skeleton-app laravel-app dev-main --repository='{"type": "vcs", "url": "https://github.com/uxmaltech/skeleton-laravel-app.git"}' --no-cache
cd laravel-app
npm install
cp .env.example .env
php artisan key:generate
php artisan migrate
# See full installation instructions below
```

## 🛠️ Installation and Setup

### Prerequisites

#### For Local Development
- PHP 8.2 or higher
- Composer
- Node.js 18+ and npm
- Database (MySQL, PostgreSQL, SQLite)
- Redis server (for CBQ functionality)

#### For Docker Deployment
- Docker
- Docker Compose

### Choose Your Setup Method

1. **Local Development**: Follow the installation steps below for traditional setup
2. **Docker Deployment**: Skip to the [Docker Deployment](#-docker-deployment) section for containerized setup

### 1. Create Project From Skeleton (Recommended)

```bash
composer create-project uxmaltech/uxmal-skeleton-app laravel-app dev-main --repository='{"type": "vcs", "url": "https://github.com/uxmaltech/skeleton-laravel-app.git"}' --no-cache
cd laravel-app
```

### Alternative: Clone the Repository Directly

Use this path **only** when you are developing or maintaining the skeleton template itself.
For new product/application projects, use `composer create-project` from the previous step.

```bash
git clone https://github.com/uxmaltech/skeleton-laravel-app.git
cd skeleton-laravel-app
```

### 2. Install Dependencies

```bash
composer install
npm install
```

### 3. Configure Environment Variables

```bash
cp .env.example .env
php artisan key:generate
```

Review and configure all variables in the `.env` file, especially:

#### Database Configuration
- `DB_CONNECTION` - Database type (sqlite, mysql, pgsql)
- `DB_HOST`, `DB_PORT`, `DB_DATABASE`, `DB_USERNAME`, `DB_PASSWORD`

#### Application Settings
- `APP_NAME` - Application name
- `APP_ENV` - Environment (local, production)
- `APP_KEY` - Application encryption key
- `APP_URL` - Application URL

#### CBQ (Command Bus Query) Configuration
- `UXMAL_BACKEND_CBQ_REDIS_QUEUE` - Redis queue name
- `UXMAL_BACKEND_CBQ_REDIS_HOST` - Redis server host
- `UXMAL_BACKEND_CBQ_REDIS_PORT` - Redis server port
- `UXMAL_BACKEND_CBQ_REDIS_PASSWORD` - Redis authentication password
- `UXMAL_BACKEND_CBQ_REDIS_SCHEME` - Connection scheme (tcp/tls)
- `UXMAL_BACKEND_CBQ_REDIS_SSL_VERIFY_PEER` - SSL peer verification
- `UXMAL_BACKEND_CBQ_REDIS_SSL_VERIFY_PEER_NAME` - SSL peer name verification

#### Uxmal Backoffice UI Configuration
- `UXMALTECH_UI_ASSETS_URL` - UI assets path
- `UXMALTECH_UI_ASSETS_LAZY_LOAD` - Enable lazy loading of assets
- `UXMAL_BACKOFFICE_UI` - UI theme (bootstrap5)
- `UXMALTECH_BACKOFFICE_UI_LAYOUT_ORIENTATION` - Layout orientation (vertical/horizontal)
- `UXMAL_BACKOFFICE_UI_TIDIFY` - Enable UI tidification
- `UXMAL_BACKOFFICE_LOGO_LIGHT` - Light theme logo path
- `UXMAL_BACKOFFICE_COMPANY_NAME` - Company name for branding
- `UXMAL_BACKOFFICE_UI_USE_ADR_001` - Use ADR-001 architecture pattern

#### Cache and Queue Settings
- `CACHE_STORE` - Cache driver (database, redis, file)
- `QUEUE_CONNECTION` - Queue driver (database, redis, sync)

### 4. Configure Local SQLite (Optional)

```bash
touch database/database.sqlite
```

### 5. Build Backoffice UI Assets

```bash
cd vendor/uxmaltech/backoffice-ui
npm install
npm run build
cd ../../../
```

### 6. Run Database Migrations

```bash
php artisan migrate
```

### 7. Start Development Servers

**Terminal 1 - Laravel Development Server:**

```bash
php artisan serve --port=8000
```

**Terminal 2 - Vite Development Server (recommended for dev):**

```bash
npm run dev
```

**Optional - CBQ Daemon (only if you add commands/queries):**

```bash
php artisan uxmaltech:cbq-daemon --broker=default
```

**Available NPM Scripts:**
- `npm run dev` - Start Vite development server with hot reloading
- `npm run build` - Build production assets

### 8. Access the Application

Open your web browser and visit: http://127.0.0.1:8000

## 🐳 Docker Deployment

### Production Docker Setup

For production deployment using Docker containers:

```bash
# Create project from skeleton package/repository
composer create-project uxmaltech/uxmal-skeleton-app laravel-app dev-main --repository='{"type": "vcs", "url": "https://github.com/uxmaltech/skeleton-laravel-app.git"}' --no-cache
cd laravel-app

# Navigate to Docker configuration
cd resources/docker

# Run with Docker Compose
docker-compose up -d
```

The application will be available at: http://localhost:8002

**Included Services:**
- **Laravel Application**: Main web application
- **Redis**: For caching and CBQ functionality
- **Python Backend**: Additional backend services
- **All Dependencies**: Pre-configured and ready to use

### Development Docker Setup

For development with live code reloading:

```bash
# Navigate to Docker configuration
cd resources/docker

# Use development Docker compose
docker-compose -f docker-compose-dev.yml up
```

This setup includes:
- **Laravel App**: Available at http://localhost:8002
- **Vite Dev Server**: Available at http://localhost:5173 (hot reloading)
- **Python Backend**: Available at http://localhost:5001
- **Redis**: Internal service for CBQ
- **Live Code Reloading**: Changes reflect immediately during development

### Custom Docker Build

To build your own Docker image:

```bash
cd resources/docker/laravel-app

# For production build
./build.sh

# For development build with local repositories
DEV_MODE=1 ./build.sh
```

### Single Container Run

Alternatively, you can run a pre-built container directly:

```bash
# Make sure you have a .env file with your configuration
cp .env.example .env

# Run the container
cd resources/docker/laravel-app
./run.sh
```

This will run the application at: http://localhost:8002

## 🏗️ Project Architecture

```
app/Domains/                              # Domain modules (auto-registered)
app/Http/Controllers/RootController.php   # Renders MasterLayout
app/Services/UxmalSkeletonAppService.php  # Side menu + top bar registration
app/Http/Middleware/EnsureRootUserForNonProduction.php
app/Http/Middleware/ForceHttpsRequest.php
resources/js/app.js                       # Backoffice UI bootstrap
routes/web.php                            # Root route
```

The `app/Domains` directory is intentionally empty. Add your modules there and they will be auto-registered.

## 🎨 Technologies Used

- **Backend**: Laravel 12, PHP 8.2+
- **Frontend**: Livewire 3, Alpine.js, Bootstrap 5
- **UI Framework**: Uxmal Backoffice UI
- **Build Tool**: Vite
- **Database**: MySQL/PostgreSQL/SQLite
- **Cache & Queue**: Redis
- **CQRS**: Uxmal CBQ System
- **Deployment**: Docker, Docker Compose
- **Monitoring**: OpenTelemetry, Sentry

## 📝 Application Usage

1. **Create Task**: Enter a title (required) and optional description
2. **Mark as Completed**: Click on the circular icon of the task
3. **View Server Information**: Click on "Server Information"
4. **Refresh List**: Click on "Refresh tasks"

## ✅ Tests

Run the test suite:

```bash
./vendor/bin/pest
```

Run frontend production build:

```bash
npm run build
```

## Development Notes

### Local Development Setup
- **CBQ Daemon Required**: The CBQ daemon must be running for commands and queries to work
- **Redis Server**: Redis must be running for CBQ functionality
- **Three Terminals**: You need to run three separate terminals for full functionality
- **Backoffice UI Build**: The backoffice UI must be built before running the application

### Docker Setup
- **Container Dependencies**: All services are automatically configured in Docker
- **Port Mapping**: Ensure ports 8002, 5173, and 5001 are available
- **Volume Mounts**: Development setup requires proper volume mounting for live reloading

### Configuration
- **Environment Variables**: Properly configure `.env` file for your environment
- **Redis Configuration**: CBQ system requires Redis with proper connection settings
- **SSL Settings**: Configure SSL verification settings for production Redis instances

## 🐛 Troubleshooting

### Backoffice UI assets missing

```bash
cd vendor/uxmaltech/backoffice-ui && npm install && npm run build && cd ../../../
```

### Cache Issues

```bash
php artisan cache:clear
php artisan config:clear
php artisan view:clear
```

### Dependency Issues

```bash
composer install --no-cache
npm install --no-cache
```

### CBQ Daemon Issues

```bash
# Make sure the CBQ daemon is running
php artisan uxmaltech:cbq-daemon --broker=default
```

### Backoffice UI Issues

```bash
# Rebuild the backoffice UI
cd ./vendor/uxmaltech/backoffice-ui && npm install && npm run build && cd ../../..
```

### Docker Issues

#### Container Build Failures

```bash
# Clean Docker cache and rebuild
docker system prune -a
cd resources/docker/laravel-app
./build.sh
```

#### Port Conflicts

If ports 8002, 5173, or 5001 are already in use:

```bash
# Check which processes are using the ports
sudo netstat -tulnp | grep :8002
sudo netstat -tulnp | grep :5173

# Stop Docker containers
docker-compose down

# Edit docker-compose.yml to use different ports
```

#### Redis Connection Issues

```bash
# Check Redis container status
docker-compose ps redis

# Restart Redis service
docker-compose restart redis

# Check Redis logs
docker-compose logs redis
```

#### Volume Mount Issues (Development Setup)

Ensure the paths in `docker-compose-dev.yml` match your local directory structure:

```bash
# Edit the volume paths in docker-compose-dev.yml to match your setup
# Example paths that may need adjustment:
# - /Users/yourusername/Documents/GitHub/enmaca/uxmal-skeleton-app/
# - /Users/yourusername/Documents/GitHub/uxmaltech/core
```

### Missing PHP Extensions

If you encounter missing extension errors:

```bash
# For rdkafka extension (CBQ)
sudo apt-get install php-rdkafka  # Ubuntu/Debian
# or
brew install php@8.3-rdkafka      # macOS

# For opentelemetry extension
# Follow installation guide at: https://opentelemetry.io/docs/php/

# Temporary workaround - ignore platform requirements
composer install --ignore-platform-req=ext-rdkafka --ignore-platform-req=ext-opentelemetry
```
