// Die ersten drei Spalten beschreiben den Bahnhof selbst. Beim Sprung
// zu einem Nachbarbahnhof muss auch ein ausgeblendetes Ziel sichtbar sein.
const filter = document.getElementById('filter');
const rows = Array.from(document.querySelectorAll('tbody tr'));
const count = document.getElementById('count');

function updateRegister() {
    const term = filter.value.trim().toLocaleLowerCase('de-CH');
    let visible = 0;
    for (const row of rows) {
        const name = Array.from(row.cells).slice(0, 3).map(cell => cell.textContent).join(' ');
        row.hidden = !name.toLocaleLowerCase('de-CH').includes(term);
        if (!row.hidden) visible++;
    }
    count.textContent = visible + ' / ' + rows.length;
}

filter.addEventListener('input', updateRegister);
document.querySelector('tbody').addEventListener('click', event => {
    if (!event.target.closest('a')) return;
    filter.value = '';
    updateRegister();
});
updateRegister();
