// SBB JRPG – Browserinteraktion des technischen Handbuchs.
// Die Fachtexte bleiben in den HTML-Kapiteln. Das Archiv liest nur diese Struktur.
const searchInput = document.getElementById('search');
const chapters = Array.from(document.querySelectorAll('main section'));
const searchStatus = document.getElementById('status');
const themeButton = document.getElementById('theme');

// Zeilenumbrüche und Einrückungen dürfen mehrteilige Suchbegriffe nicht stören.
function normalizeSearchText(text) {
    return text.replace(/\s+/g, ' ').trim().toLocaleLowerCase();
}

// Archivnotizen sind nicht Teil der professionellen Suche.
const chapterIndex = chapters.map((chapter) => {
    const searchableChapter = chapter.cloneNode(true);
    searchableChapter.querySelectorAll('aside[data-view="archive"]').forEach((note) => note.remove());
    return normalizeSearchText(searchableChapter.textContent);
});

function updateSearch() {
    const term = normalizeSearchText(searchInput.value);
    let visibleCount = 0;

    chapters.forEach((chapter, index) => {
        const matches = chapterIndex[index].includes(term);
        chapter.hidden = !matches;
        if (matches) {
            visibleCount++;
        }
    });

    searchStatus.textContent = visibleCount + ' / ' + chapters.length + ' Kapitel';
}

searchInput.addEventListener('input', updateSearch);

// Ein Kapitelverweis hebt die Suche auf, damit auch ausgeblendete Ziele erreichbar sind.
document.querySelectorAll('nav a').forEach((chapterLink) => {
    chapterLink.addEventListener('click', () => {
        searchInput.value = '';
        updateSearch();
    });
});

// Die Ansicht wechselt lokal, ohne den Dokumentinhalt oder das Spiel zu verändern.
themeButton.addEventListener('click', () => {
    const darkMode = document.body.classList.toggle('dark');
    themeButton.setAttribute('aria-pressed', String(darkMode));
});

// Berücksichtigt auch vom Browser wiederhergestellte Suchbegriffe.
updateSearch();
