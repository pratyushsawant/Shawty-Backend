#!/bin/bash

# AI Content Creator - Master Startup Script
# This script automatically handles dependency installation and runs the application

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Function to print colored output
print_status() {
    echo -e "${BLUE}[INFO]${NC} $1"
}

print_success() {
    echo -e "${GREEN}[SUCCESS]${NC} $1"
}

print_warning() {
    echo -e "${YELLOW}[WARNING]${NC} $1"
}

print_error() {
    echo -e "${RED}[ERROR]${NC} $1"
}

# Function to check if a command exists
command_exists() {
    command -v "$1" >/dev/null 2>&1
}

# Get the directory where the script is located
SCRIPT_DIR="$( cd "$( dirname "${BASH_SOURCE[0]}" )" && pwd )"
cd "$SCRIPT_DIR"

print_status "Starting AI Content Creator setup..."

# Check for Python
print_status "Checking Python installation..."
if ! command_exists python3; then
    print_error "Python 3 is not installed. Please install Python 3.8 or higher."
    exit 1
fi

PYTHON_VERSION=$(python3 --version | cut -d' ' -f2 | cut -d'.' -f1,2)
print_success "Found Python $PYTHON_VERSION"

# Check for Node.js
print_status "Checking Node.js installation..."
if ! command_exists node; then
    print_error "Node.js is not installed. Please install Node.js 14 or higher."
    exit 1
fi

NODE_VERSION=$(node --version)
print_success "Found Node.js $NODE_VERSION"

# Check for npm
if ! command_exists npm; then
    print_error "npm is not installed. Please install npm."
    exit 1
fi

# Setup Backend
print_status "Setting up Backend..."
cd "$SCRIPT_DIR/backend"

# Create virtual environment if it doesn't exist
if [ ! -d "venv" ]; then
    print_status "Creating Python virtual environment..."
    python3 -m venv venv
    print_success "Virtual environment created"
else
    print_success "Virtual environment already exists"
fi

# Activate virtual environment
print_status "Activating virtual environment..."
source venv/bin/activate

# Check if dependencies need to be installed
INSTALL_BACKEND_DEPS=false

if [ ! -f "venv/.dependencies_installed" ]; then
    INSTALL_BACKEND_DEPS=true
else
    # Check if requirements.txt has been modified since last install
    if [ "requirements.txt" -nt "venv/.dependencies_installed" ]; then
        print_warning "requirements.txt has been modified since last install"
        INSTALL_BACKEND_DEPS=true
    fi
fi

if [ "$INSTALL_BACKEND_DEPS" = true ]; then
    print_status "Installing Python dependencies..."
    pip install --upgrade pip
    pip install -r requirements.txt
    touch venv/.dependencies_installed
    print_success "Python dependencies installed"
else
    print_success "Python dependencies already installed and up to date"
fi

# Check for .env file
if [ ! -f ".env" ]; then
    print_warning ".env file not found in backend directory"
    print_warning "Please create a .env file with your GOOGLE_AI_API_KEY"
fi

# Setup Frontend
print_status "Setting up Frontend..."
cd "$SCRIPT_DIR/frontend"

# Check if node_modules exists and is up to date
INSTALL_FRONTEND_DEPS=false

if [ ! -d "node_modules" ]; then
    INSTALL_FRONTEND_DEPS=true
else
    # Check if package.json has been modified since last install
    if [ "package.json" -nt "node_modules/.last_install" ]; then
        print_warning "package.json has been modified since last install"
        INSTALL_FRONTEND_DEPS=true
    fi
fi

if [ "$INSTALL_FRONTEND_DEPS" = true ]; then
    print_status "Installing Node.js dependencies..."
    npm install
    touch node_modules/.last_install
    print_success "Node.js dependencies installed"
else
    print_success "Node.js dependencies already installed and up to date"
fi

# Start the application
cd "$SCRIPT_DIR"
print_success "Setup complete!"
echo ""
print_status "Starting AI Content Creator..."
echo ""

# Create log directory if it doesn't exist
mkdir -p logs

# Function to cleanup on exit
cleanup() {
    print_warning "Shutting down services..."
    kill $BACKEND_PID 2>/dev/null || true
    kill $FRONTEND_PID 2>/dev/null || true
    print_success "Services stopped"
    exit 0
}

trap cleanup SIGINT SIGTERM

# Start Backend
print_status "Starting Flask backend on http://localhost:5000"
cd "$SCRIPT_DIR/backend"
source venv/bin/activate
FLASK_RUN_PORT=5000 python run.py > ../logs/backend.log 2>&1 &
BACKEND_PID=$!
print_success "Backend started (PID: $BACKEND_PID)"

# Wait a moment for backend to start
sleep 3

# Start Frontend
print_status "Starting Next.js frontend on http://localhost:3000"
cd "$SCRIPT_DIR/frontend"
npm run dev > ../logs/frontend.log 2>&1 &
FRONTEND_PID=$!
print_success "Frontend started (PID: $FRONTEND_PID)"

echo ""
print_success "==================================="
print_success "AI Content Creator is now running!"
print_success "==================================="
echo ""
print_status "Frontend: http://localhost:3000"
print_status "Backend:  http://localhost:5000"
echo ""
print_status "Logs are being written to:"
print_status "  - Backend:  logs/backend.log"
print_status "  - Frontend: logs/frontend.log"
echo ""
print_warning "Press Ctrl+C to stop all services"
echo ""

# Wait for processes
wait $BACKEND_PID $FRONTEND_PID
