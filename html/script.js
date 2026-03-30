// Advanced FiveM System - JavaScript
// Created by D

let playerData = {};
let config = {};
let isMenuOpen = false;
let respawnTimer = 5;

// Listen for messages from FiveM
window.addEventListener('message', function(event) {
    const data = event.data;
    
    switch (data.action) {
        case 'updateHUD':
            updateHUD(data);
            break;
        case 'openMenu':
            openMenu(data);
            break;
        case 'closeMenu':
            closeMenu();
            break;
        case 'showNotification':
            showNotification(data.message, data.type);
            break;
        case 'showDeathScreen':
            showDeathScreen();
            break;
        case 'hideDeathScreen':
            hideDeathScreen();
            break;
        case 'updatePlayerData':
            playerData = data.playerData;
            break;
    }
});

// Update HUD
function updateHUD(data) {
    document.getElementById('money').textContent = `$${data.money.toLocaleString()}`;
    document.getElementById('bank').textContent = `$${data.bank.toLocaleString()}`;
    
    const healthBar = document.getElementById('health-bar');
    const armorBar = document.getElementById('armor-bar');
    
    if (healthBar) {
        healthBar.style.width = `${data.health}%`;
    }
    
    if (armorBar) {
        armorBar.style.width = `${data.armor}%`;
    }
}

// Open main menu
function openMenu(data) {
    if (isMenuOpen) return;
    
    isMenuOpen = true;
    playerData = data.playerData;
    config = data.config;
    
    // Update player info
    document.getElementById('player-money').textContent = `$${data.playerData.money.toLocaleString()}`;
    document.getElementById('player-bank').textContent = `$${data.playerData.bank.toLocaleString()}`;
    document.getElementById('player-job').textContent = data.playerData.job || 'Unemployed';
    
    // Load vehicles
    loadVehicles(data.vehicles || []);
    
    // Load houses
    loadHouses(data.houses || []);
    
    // Show menu
    document.getElementById('main-menu').classList.remove('hidden');
    
    // Focus on input
    setTimeout(() => {
        document.getElementById('vehicle-model')?.focus();
    }, 100);
}

// Close main menu
function closeMenu() {
    isMenuOpen = false;
    document.getElementById('main-menu').classList.add('hidden');
    
    // Send message to FiveM
    fetch(`https://client/closeMenu`, {
        method: 'POST',
        headers: {
            'Content-Type': 'application/json; charset=UTF-8',
        },
        body: JSON.stringify({})
    });
}

// Load vehicles
function loadVehicles(vehicles) {
    const vehicleList = document.getElementById('vehicle-list');
    vehicleList.innerHTML = '';
    
    if (vehicles.length === 0) {
        vehicleList.innerHTML = '<div class="no-items">No vehicles owned</div>';
        return;
    }
    
    vehicles.forEach(vehicle => {
        const item = document.createElement('div');
        item.className = 'item-list-item';
        item.innerHTML = `
            <div>
                <div class="item-name">${vehicle.model}</div>
                <div class="item-details">Plate: ${vehicle.plate} | Fuel: ${Math.round(vehicle.fuel || 100)}%</div>
            </div>
            <div>
                <button onclick="spawnVehicleFromList('${vehicle.model}', '${vehicle.plate}')" class="spawn-btn">Spawn</button>
            </div>
        `;
        vehicleList.appendChild(item);
    });
}

// Load houses
function loadHouses(houses) {
    const houseList = document.getElementById('house-list');
    houseList.innerHTML = '';
    
    if (houses.length === 0) {
        houseList.innerHTML = '<div class="no-items">No houses owned</div>';
        return;
    }
    
    houses.forEach(house => {
        const item = document.createElement('div');
        item.className = 'item-list-item';
        item.innerHTML = `
            <div>
                <div class="item-name">House #${house.house_id}</div>
                <div class="item-details">Owned since ${new Date(house.created_at).toLocaleDateString()}</div>
            </div>
            <div>
                <button onclick="enterHouse('${house.house_id}')" class="enter-btn">Enter</button>
            </div>
        `;
        houseList.appendChild(item);
    });
}

// Spawn vehicle
function spawnVehicle() {
    const model = document.getElementById('vehicle-model').value.trim();
    
    if (!model) {
        showNotification('Please enter a vehicle model', 'error');
        return;
    }
    
    // Send to FiveM
    fetch(`https://client/spawnVehicle`, {
        method: 'POST',
        headers: {
            'Content-Type': 'application/json; charset=UTF-8',
        },
        body: JSON.stringify({ model })
    });
    
    // Clear input
    document.getElementById('vehicle-model').value = '';
    
    showNotification(`Spawning ${model}...`, 'info');
}

// Spawn vehicle from list
function spawnVehicleFromList(model, plate) {
    // Send to FiveM
    fetch(`https://client/spawnVehicle`, {
        method: 'POST',
        headers: {
            'Content-Type': 'application/json; charset=UTF-8',
        },
        body: JSON.stringify({ model, plate })
    });
    
    showNotification(`Spawning ${model} (${plate})...`, 'info');
}

// Enter house
function enterHouse(houseId) {
    // Send to FiveM
    fetch(`https://client/enterHouse`, {
        method: 'POST',
        headers: {
            'Content-Type': 'application/json; charset=UTF-8',
        },
        body: JSON.stringify({ houseId })
    });
    
    showNotification(`Entering house #${houseId}...`, 'info');
}

// Transfer money
function transferMoney() {
    const amount = parseInt(document.getElementById('transfer-amount').value);
    const from = document.getElementById('transfer-from').value;
    const to = document.getElementById('transfer-to').value;
    
    if (!amount || amount <= 0) {
        showNotification('Please enter a valid amount', 'error');
        return;
    }
    
    if (from === to) {
        showNotification('Cannot transfer to same account', 'error');
        return;
    }
    
    // Check if player has enough money
    if (from === 'cash' && playerData.money < amount) {
        showNotification('Not enough cash', 'error');
        return;
    }
    
    if (from === 'bank' && playerData.bank < amount) {
        showNotification('Not enough bank balance', 'error');
        return;
    }
    
    // Send to FiveM
    fetch(`https://client/transferMoney`, {
        method: 'POST',
        headers: {
            'Content-Type': 'application/json; charset=UTF-8',
        },
        body: JSON.stringify({ amount, from, to })
    });
    
    // Clear form
    document.getElementById('transfer-amount').value = '';
    
    showNotification(`Transferring $${amount.toLocaleString()} from ${from} to ${to}...`, 'info');
}

// Show notification
function showNotification(message, type = 'info') {
    const container = document.getElementById('notifications');
    
    const notification = document.createElement('div');
    notification.className = `notification ${type}`;
    notification.innerHTML = `
        <div class="notification-content">
            <div class="notification-message">${message}</div>
            <button class="notification-close" onclick="this.parentElement.parentElement.remove()">×</button>
        </div>
    `;
    
    container.appendChild(notification);
    
    // Auto remove after 5 seconds
    setTimeout(() => {
        notification.style.animation = 'slideOut 0.3s ease';
        setTimeout(() => {
            if (notification.parentElement) {
                notification.remove();
            }
        }, 300);
    }, 5000);
}

// Show death screen
function showDeathScreen() {
    document.getElementById('death-screen').classList.remove('hidden');
    startRespawnTimer();
}

// Hide death screen
function hideDeathScreen() {
    document.getElementById('death-screen').classList.add('hidden');
    respawnTimer = 5;
}

// Start respawn timer
function startRespawnTimer() {
    respawnTimer = 5;
    const timerElement = document.getElementById('respawn-timer');
    
    const interval = setInterval(() => {
        respawnTimer--;
        timerElement.textContent = respawnTimer;
        
        if (respawnTimer <= 0) {
            clearInterval(interval);
        }
    }, 1000);
}

// Keyboard shortcuts
document.addEventListener('keydown', function(event) {
    if (isMenuOpen) {
        // ESC to close menu
        if (event.key === 'Escape') {
            closeMenu();
        }
        
        // Enter to spawn vehicle
        if (event.key === 'Enter') {
            const vehicleInput = document.getElementById('vehicle-model');
            if (document.activeElement === vehicleInput) {
                spawnVehicle();
            }
        }
    }
});

// Form validation
function validateForm(formData) {
    for (const [key, value] of Object.entries(formData)) {
        if (!value || value.trim() === '') {
            showNotification(`Please fill in ${key}`, 'error');
            return false;
        }
    }
    return true;
}

// Format currency
function formatCurrency(amount) {
    return new Intl.NumberFormat('en-US', {
        style: 'currency',
        currency: 'USD'
    }).format(amount);
}

// Format date
function formatDate(dateString) {
    return new Date(dateString).toLocaleDateString();
}

// Loading screen
function showLoadingScreen() {
    document.getElementById('loading-screen').classList.remove('hidden');
}

function hideLoadingScreen() {
    document.getElementById('loading-screen').classList.add('hidden');
}

// Initialize
document.addEventListener('DOMContentLoaded', function() {
    // Hide loading screen after a short delay
    setTimeout(() => {
        hideLoadingScreen();
    }, 2000);
    
    // Add smooth scrolling
    document.documentElement.style.scrollBehavior = 'smooth';
    
    // Add focus styles
    document.addEventListener('focusin', function(e) {
        if (e.target.tagName === 'INPUT' || e.target.tagName === 'SELECT') {
            e.target.style.outline = '2px solid #00ff88';
        }
    });
    
    document.addEventListener('focusout', function(e) {
        if (e.target.tagName === 'INPUT' || e.target.tagName === 'SELECT') {
            e.target.style.outline = 'none';
        }
    });
});

// Utility functions
function debounce(func, wait) {
    let timeout;
    return function executedFunction(...args) {
        const later = () => {
            clearTimeout(timeout);
            func(...args);
        };
        clearTimeout(timeout);
        timeout = setTimeout(later, wait);
    };
}

function throttle(func, limit) {
    let inThrottle;
    return function() {
        const args = arguments;
        const context = this;
        if (!inThrottle) {
            func.apply(context, args);
            inThrottle = true;
            setTimeout(() => inThrottle = false, limit);
        }
    };
}

// Error handling
window.addEventListener('error', function(e) {
    console.error('JavaScript Error:', e.error);
});

window.addEventListener('unhandledrejection', function(e) {
    console.error('Unhandled Promise Rejection:', e.reason);
});

// Performance monitoring
const observer = new PerformanceObserver((list) => {
    for (const entry of list.getEntries()) {
        if (entry.entryType === 'measure') {
            console.log(`Performance: ${entry.name} took ${entry.duration}ms`);
        }
    }
});

observer.observe({ entryTypes: ['measure'] });

// Export functions for FiveM
window.showNotification = showNotification;
window.closeMenu = closeMenu;
window.spawnVehicle = spawnVehicle;
window.transferMoney = transferMoney;
window.enterHouse = enterHouse;
window.spawnVehicleFromList = spawnVehicleFromList;
