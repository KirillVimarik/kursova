"""Blueprint: flights — view, create, update status."""
from flask import Blueprint, render_template, request, redirect, url_for, flash, jsonify

from ..db import query_all, query_one, execute

bp = Blueprint("flights", __name__, url_prefix="/flights")


@bp.get("/")
def index():
    status = request.args.get("status")
    search = request.args.get("q", "").strip()
    sql = "SELECT * FROM v_flight_schedule WHERE 1=1"
    params = []
    if status:
        sql += " AND status = %s"
        params.append(status)
    if search:
        sql += " AND flight_number LIKE %s"
        params.append(f"%{search}%")
    sql += " ORDER BY scheduled_departure"
    rows = query_all(sql, params)
    return render_template("flights.html", flights=rows,
                           status=status, q=search)


@bp.get("/new")
def new():
    aircraft = query_all("SELECT aircraft_id, registration, model FROM aircraft WHERE status='active'")
    airports = query_all("SELECT airport_id, iata_code, name FROM airport ORDER BY iata_code")
    gates    = query_all("SELECT gate_id, terminal, number FROM gate WHERE status='free'")
    runways  = query_all("SELECT runway_id, designation FROM runway WHERE status='operational'")
    dispatchers = query_all("SELECT dispatcher_id, first_name, last_name FROM dispatcher")
    return render_template("flight_form.html",
                           aircraft=aircraft, airports=airports,
                           gates=gates, runways=runways,
                           dispatchers=dispatchers, flight=None)


@bp.post("/")
def create():
    form = request.form
    fid = execute(
        """INSERT INTO flight (flight_number, aircraft_id,
             departure_airport_id, arrival_airport_id,
             scheduled_departure, scheduled_arrival,
             gate_id, runway_id, dispatcher_id, status)
           VALUES (%s,%s,%s,%s,%s,%s,%s,%s,%s,%s)""",
        (form["flight_number"], form["aircraft_id"],
         form["departure_airport_id"], form["arrival_airport_id"],
         form["scheduled_departure"], form["scheduled_arrival"],
         form.get("gate_id") or None, form.get("runway_id") or None,
         form.get("dispatcher_id") or None,
         form.get("status", "scheduled")))
    flash(f"Рейс створено (ID {fid})", "success")
    return redirect(url_for("flights.index"))


@bp.post("/<int:flight_id>/status")
def set_status(flight_id):
    new_status = request.form["status"]
    execute("UPDATE flight SET status=%s WHERE flight_id=%s",
            (new_status, flight_id))
    flash("Статус оновлено", "success")
    return redirect(url_for("flights.index"))


@bp.get("/<int:flight_id>")
def show(flight_id):
    flight = query_one("SELECT * FROM v_flight_schedule WHERE flight_id=%s",
                       (flight_id,))
    if not flight:
        return "Not found", 404
    crew = query_all(
        """SELECT c.* FROM crew c
              JOIN flight_crew fc ON fc.crew_id = c.crew_id
             WHERE fc.flight_id = %s""", (flight_id,))
    passengers = query_all(
        """SELECT p.*, b.seat, b.class, b.price FROM passenger p
              JOIN booking b ON b.passenger_id = p.passenger_id
             WHERE b.flight_id = %s ORDER BY b.seat""", (flight_id,))
    return render_template("flight_detail.html",
                           flight=flight, crew=crew, passengers=passengers)


# ---------- JSON API ------------------------------------------------------

@bp.get("/api/active")
def api_active():
    return jsonify(query_all("SELECT * FROM v_active_flights"))
