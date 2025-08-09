// Miner data with price and image class
const miners = [
    { id: 1, name: 'Miner #1', hashrate: '100 TH/s', price: 400, imgClass: 'miner1', desc: 'Top-tier miner with high hashrate and efficiency.' },
    { id: 2, name: 'Miner #2', hashrate: '80 TH/s', price: 300, imgClass: 'miner2', desc: 'Balanced miner for steady returns.' },
    { id: 3, name: 'Miner #3', hashrate: '60 TH/s', price: 200, imgClass: 'miner3', desc: 'Entry-level miner, affordable and reliable.' }
];

// Persistent wallet and miners
const WALLET_KEY = 'cryptologik_wallet';
const USER_MINERS_KEY = 'cryptologik_miners';
let wallet = 1000;
let userMiners = [];

function loadState() {
    const w = localStorage.getItem(WALLET_KEY);
    wallet = w !== null ? parseInt(w) : 1000;
    const m = localStorage.getItem(USER_MINERS_KEY);
    userMiners = m ? JSON.parse(m) : [];
}

function saveState() {
    localStorage.setItem(WALLET_KEY, wallet);
    localStorage.setItem(USER_MINERS_KEY, JSON.stringify(userMiners));
}

const minersTab = document.getElementById('miners-tab');
const marketplaceTab = document.getElementById('marketplace-tab');
const minersGrid = document.getElementById('miners-grid');
const marketplace = document.getElementById('marketplace');
const minersTitle = document.getElementById('miners-title');
const walletBalance = document.getElementById('wallet-balance');
const minerModal = document.getElementById('miner-modal');
const modalBody = document.getElementById('modal-body');
const closeModalBtn = document.getElementById('close-modal');

function updateWalletDisplay() {
    walletBalance.textContent = wallet;
}

function renderUserMiners() {
    minersGrid.innerHTML = '';
    if (userMiners.length === 0) {
        minersTitle.textContent = 'My Miners';
        minersGrid.innerHTML = '<p style="color:#FFD600;text-align:center;width:100%;">No miners yet. Purchase from the Marketplace.</p>';
    } else {
        minersTitle.textContent = 'My Miners';
        userMiners.forEach(minerId => {
            const miner = miners.find(m => m.id === minerId);
            if (!miner) return;
            const card = document.createElement('div');
            card.className = 'miner-card';
            card.innerHTML = `
                <div class="miner-img miner-anim ${miner.imgClass}"></div>
                <div class="miner-info">
                    <h3>${miner.name}</h3>
                    <p>Hashrate: ${miner.hashrate}</p>
                    <button class="btn-primary manage-btn" data-miner="${miner.id}">Manage</button>
                    <button class="btn-secondary sell-btn" data-miner="${miner.id}">Sell</button>
                </div>
            `;
            minersGrid.appendChild(card);
        });
    }
}

function showMiners() {
    minersTab.classList.add('active');
    marketplaceTab.classList.remove('active');
    minersGrid.style.display = '';
    marketplace.style.display = 'none';
    renderUserMiners();
}

function showMarketplace() {
    minersTab.classList.remove('active');
    marketplaceTab.classList.add('active');
    minersGrid.style.display = 'none';
    marketplace.style.display = '';
}

// Tab switching
minersTab.addEventListener('click', function(e) {
    e.preventDefault();
    showMiners();
});
marketplaceTab.addEventListener('click', function(e) {
    e.preventDefault();
    showMarketplace();
});

// Buy buttons with confirmation and wallet check
marketplace.addEventListener('click', function(e) {
    if (e.target.classList.contains('buy-btn')) {
        const minerId = parseInt(e.target.getAttribute('data-miner'));
        const miner = miners.find(m => m.id === minerId);
        if (miner && !userMiners.includes(minerId)) {
            if (wallet < miner.price) {
                alert('Insufficient balance!');
                return;
            }
            if (confirm(`Buy ${miner.name} for ${miner.price} USDT?`)) {
                wallet -= miner.price;
                userMiners.push(minerId);
                saveState();
                updateWalletDisplay();
                alert(`${miner.name} purchased!`);
                showMiners();
            }
        }
    }
});

// Manage button (show modal)
minersGrid.addEventListener('click', function(e) {
    if (e.target.classList.contains('manage-btn')) {
        const minerId = parseInt(e.target.getAttribute('data-miner'));
        const miner = miners.find(m => m.id === minerId);
        if (miner) {
            modalBody.innerHTML = `
                <h2>${miner.name}</h2>
                <div class="miner-img miner-anim ${miner.imgClass}" style="margin: 18px auto;"></div>
                <p><strong>Hashrate:</strong> ${miner.hashrate}</p>
                <p><strong>Description:</strong> ${miner.desc}</p>
            `;
            minerModal.style.display = 'flex';
        }
    }
});

// Sell button handler
minersGrid.addEventListener('click', function(e) {
    if (e.target.classList.contains('sell-btn')) {
        const minerId = parseInt(e.target.getAttribute('data-miner'));
        const miner = miners.find(m => m.id === minerId);
        if (miner && userMiners.includes(minerId)) {
            if (confirm(`Sell ${miner.name} for ${miner.price} USDT?`)) {
                // Remove miner from user's miners
                userMiners = userMiners.filter(id => id !== minerId);
                // Add price back to wallet
                wallet += miner.price;
                saveState();
                updateWalletDisplay();
                alert(`${miner.name} sold!`);
                renderUserMiners();
            }
        }
    }
});

closeModalBtn.addEventListener('click', function() {
    minerModal.style.display = 'none';
});
window.addEventListener('click', function(e) {
    if (e.target === minerModal) {
        minerModal.style.display = 'none';
    }
});

// On load, restore state and show miners tab
loadState();
updateWalletDisplay();
showMiners();
