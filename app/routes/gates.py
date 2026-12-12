"""Blueprint: gates and runways."""
from flask import Blueprint, render_template, request, redirect, url_for, flash

from ..db import query_all, execute, get_cursor

bp = Blueprint("gates", __name__, url_prefix="/infra")


@bp.get("/")
def index():
    gates   = query_all("SELECT * FROM gate ORDER BY terminal, number")
    runways = query_all("SELECT * FROM runway ORDER BY designation")
    return render_template("gates.html", gates=gates, runways=runways)


@bp.post("/gate/<int:gate_id>/status")
def set_gate_status(gate_id):
    execute("UPDATE gate SET status=%s WHERE gate_id=%s",
            (request.form["status"], gate_id))
    flash("Статус гейту оновлено", "success")
    return redirect(url_for("gates.index"))


@bp.post("/runway/<int:runway_id>/status")
def set_runway_status(runway_id):
    execute("UPDATE runway SET status=%s WHERE runway_id=%s",
            (request.form["status"], runway_id))
    flash("Статус ЗПС оновлено", "success")
    return redirect(url_for("gates.index"))


@bp.post("/gate/<int:gate_id>/assign")
def assign_gate(gate_id):
    flight_id = int(request.form["flight_id"])
    try:
        with get_cursor(commit=True) as cur:
            cur.callproc("sp_assign_gate", (flight_id, gate_id))
        flash("Гейт призначено рейсу", "success")
    except Exception as exc:
        flash(f"Помилка: {exc}", "danger")
    return redirect(url_for("gates.index"))
