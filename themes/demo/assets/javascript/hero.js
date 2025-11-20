(function () {
    const heroCard = document.querySelector('[data-hero-card]');
    if (!heroCard) {
        return;
    }

    fetch('/api/hero', {
        headers: {
            'Accept': 'application/json'
        }
    })
        .then((response) => (response.ok ? response.json() : Promise.reject(response)))
        .then((data) => {
            if (!data || !data.image) {
                return;
            }

            heroCard.style.setProperty('--hero-image', `url('${data.image}')`);
            heroCard.style.backgroundImage = `linear-gradient(135deg, rgba(26, 10, 59, 0.35), rgba(15, 8, 30, 0.7)), url('${data.image}')`;
            heroCard.dataset.hasImage = 'true';
        })
        .catch((error) => {
            console.warn('Hero API is unavailable', error);
        });
})();
