// Автооновлення таблиці активних рейсів кожні 30 с.
(function () {
  const table = document.getElementById("active-flights");
  if (!table) return;
  const tbody = table.tBodies[0];

  async function refresh() {
    try {
      const res = await fetch("/flights/api/active");
      if (!res.ok) return;
      const data = await res.json();
      if (!data.length) return;
      tbody.innerHTML = data.map(f => `
        <tr>
          <td><a href="/flights/${f.flight_id}">${f.flight_number}</a></td>
          <td>${f.airline}</td>
          <td>${f.aircraft}</td>
          <td>${f.from_code} → ${f.to_code}</td>
          <td>${f.scheduled_departure}</td>
          <td>${f.scheduled_arrival}</td>
          <td>${f.gate || "—"}</td>
          <td>${f.runway || "—"}</td>
          <td><span class="badge s-${f.status}">${f.status}</span></td>
        </tr>`).join("");
    } catch (e) { console.warn(e); }
  }

  setInterval(refresh, 30000);
})();
