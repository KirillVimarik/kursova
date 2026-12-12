"""Blueprint: aggregate reports for managers/dispatchers."""
from flask import Blueprint, render_template

from ..db import query_all

bp = Blueprint("reports", __name__, url_prefix="/reports")


@bp.get("/")
def index():
    by_status = query_all(
        """SELECT status, COUNT(*) AS cnt
             FROM flight
            GROUP BY status ORDER BY cnt DESC""")

    by_airline = query_all(
        """SELECT al.name AS airline, COUNT(f.flight_id) AS flights
             FROM airline al
             JOIN aircraft ac USING(airline_id)
             JOIN flight   f  ON f.aircraft_id = ac.aircraft_id
            GROUP BY al.airline_id
            ORDER BY flights DESC""")

    passenger_load = query_all(
        """SELECT f.flight_number,
                  ap1.iata_code AS from_code,
                  ap2.iata_code AS to_code,
                  COUNT(b.booking_id) AS pax,
                  ac.seats_total,
                  ROUND(COUNT(b.booking_id)/ac.seats_total*100,1) AS load_pct
             FROM flight f
             JOIN aircraft ac ON ac.aircraft_id = f.aircraft_id
             JOIN airport ap1 ON ap1.airport_id = f.departure_airport_id
             JOIN airport ap2 ON ap2.airport_id = f.arrival_airport_id
             LEFT JOIN booking b ON b.flight_id = f.flight_id
            GROUP BY f.flight_id
            ORDER BY load_pct DESC""")

    dispatcher_load = query_all(
        """SELECT CONCAT(d.first_name,' ',d.last_name) AS dispatcher,
                  d.shift,
                  COUNT(f.flight_id) AS flights
             FROM dispatcher d
             LEFT JOIN flight f ON f.dispatcher_id = d.dispatcher_id
            GROUP BY d.dispatcher_id
            ORDER BY flights DESC""")

    delayed = query_all(
        """SELECT f.flight_number,
                  TIMESTAMPDIFF(MINUTE, f.scheduled_departure,
                                COALESCE(f.actual_departure, NOW())) AS delay_min
             FROM flight f
            WHERE f.status IN ('delayed')""")

    return render_template("reports.html",
                           by_status=by_status,
                           by_airline=by_airline,
                           passenger_load=passenger_load,
                           dispatcher_load=dispatcher_load,
                           delayed=delayed)
