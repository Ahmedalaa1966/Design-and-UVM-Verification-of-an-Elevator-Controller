#!/usr/bin/env python3
"""
elv_ref_model.py - Python reference model for the two-elevator controller.

Written from the project specification (not from the RTL):
  * Building : Basement + Ground + 4 floors = 6 stops (0 = B, 1 = G, 2..5 = F1..F4)
  * Dispatcher: a busy car's cost also grows with the number of hall calls it
    already owns (pending), so new calls favour the less loaded car
  * Each floor has an UP and a DOWN hall button (no UP on top, no DOWN in basement)
  * A car answers the first call, then follows the passengers' (internal) requests
  * While moving it stops for calls in its own direction
  * After the internal requests are done it answers the remaining hall calls
  * A car never moves while its door is open

Model level : clock-cycle based, but it only promises the ORDER of stops per car
              (exact cycles are reported for debug, not for checking).

Input  : list of button presses  (cycle, kind, car, floor)
         kind = "HALL_UP" | "HALL_DOWN" | "CAR_REQ" | "RESET" | "DOOR_ON" | "DOOR_OFF"
         RESET : one line for every clock cycle the reset is held low (car/floor unused).
                 All requests are lost, both cars become idle on the floor they are at
                 and do nothing while the reset is held.
         DOOR_ON / DOOR_OFF : the door of <car> is forced open (passenger in the door or
                 faulty door sensor) / released, from this cycle on. A car never moves
                 with its door open : it waits idle, freezes on the way, or stays parked.
Output : list of stops           (cycle, car, floor) in time order

Usage:
    python3 elv_ref_model.py stimulus.txt                # print predicted stops
    python3 elv_ref_model.py stimulus.txt rtl_stops.txt  # compare with the RTL log

File formats (one item per line, '#' starts a comment):
    stimulus.txt : <cycle> <HALL_UP|HALL_DOWN|CAR_REQ|RESET|DOOR_ON|DOOR_OFF> <car> <floor>
    rtl_stops.txt: <cycle> <car> <floor>
"""

import sys
from dataclasses import dataclass, field

# --------------------------------------------------------------------------
# configuration (must match the testbench building model + DUT parameters)
# --------------------------------------------------------------------------
FLOORS        = 6      # 0 = Basement ... 5 = Floor 4
START_FLOOR   = 1      # both cars start on the Ground floor
TRAVEL_CYCLES = 20     # cycles to travel one floor
DWELL_CYCLES  = 10     # minimum cycles a car stays parked with the door open

UP, DOWN = "up", "down"


# --------------------------------------------------------------------------
# one elevator car
# --------------------------------------------------------------------------
@dataclass
class Car:
    idx:   int
    floor: int = START_FLOOR
    dir:   str = UP                 # last direction of travel
    mode:  str = "idle"             # idle | moving | parked | deciding
    travel_cnt: int = 0             # cycles spent travelling to the next floor
    dwell_cnt:  int = 0             # cycles spent parked at a floor
    just_arrived: bool = False      # reached a new floor last cycle
    door_forced:  bool = False      # door held open (passenger / faulty sensor)
    car_req: set = field(default_factory=set)   # floors chosen inside the car
    hall_up: set = field(default_factory=set)   # UP hall calls given to this car
    hall_dn: set = field(default_factory=set)   # DOWN hall calls given to this car

    # ---------------- helpers : where is the work ? ----------------
    def _any(self, floors, f):
        return any(f(x) for x in floors)

    def car_ahead(self, d):
        return self._any(self.car_req, (lambda x: x > self.floor) if d == UP else (lambda x: x < self.floor))

    def hall_ahead(self, d):
        calls = self.hall_up | self.hall_dn
        return self._any(calls, (lambda x: x > self.floor) if d == UP else (lambda x: x < self.floor))

    def hall_here(self, d):
        return self.floor in (self.hall_up if d == UP else self.hall_dn)

    @staticmethod
    def opposite(d):
        return DOWN if d == UP else UP

    # ---------------- reset ----------------
    def reset(self):
        """asynchronous reset : all requests lost, idle on the current floor
        (the floor is the sensor value, so the car keeps it; a part-travelled floor is lost)"""
        self.dir          = UP
        self.mode         = "idle"
        self.travel_cnt   = 0
        self.dwell_cnt    = 0
        self.just_arrived = False
        self.car_req.clear()
        self.hall_up.clear()
        self.hall_dn.clear()

    # ---------------- actions ----------------
    def _park(self, events, now):
        """stop at the current floor and open the door"""
        self.mode = "parked"
        self.dwell_cnt = 0
        events.append((now, self.idx, self.floor))

    def _move(self, d):
        self.mode = "moving"
        self.dir = d
        self.travel_cnt = 0
        self.just_arrived = False

    # ---------------- one clock cycle ----------------
    def step(self, now, events, served):
        """advance this car by one clock cycle.
        events : list to append (cycle, car, floor) stops to
        served : list to append served hall calls (direction, floor) to"""

        if self.mode == "idle":
            # 1) something on my own floor -> open the door here
            if self.floor in self.car_req or self.hall_here(UP) or self.hall_here(DOWN):
                if self.hall_here(UP):
                    self.dir = UP
                elif self.hall_here(DOWN):
                    self.dir = DOWN
                self._park(events, now)
            # door held open : never start moving
            elif self.door_forced:
                pass
            # 2) otherwise go towards the work (internal requests first)
            elif self.car_ahead(UP) or (not self.car_ahead(DOWN) and self.hall_ahead(UP)):
                self._move(UP)
            elif self.car_ahead(DOWN) or self.hall_ahead(DOWN):
                self._move(DOWN)

        elif self.mode == "moving":
            if self.just_arrived:
                self.just_arrived = False
                d = self.dir
                if self.floor in self.car_req or self.hall_here(d):
                    self._park(events, now)                      # stop on the way
                    return
                if not (self.car_ahead(d) or self.hall_ahead(d)):
                    if self.hall_here(self.opposite(d)):         # last floor : turn around
                        self.dir = self.opposite(d)
                        self._park(events, now)
                    else:
                        self.mode = "deciding"                   # nothing left that way
                    return
            # building : keep travelling (a door forced open stops the car, the travel restarts)
            if self.door_forced:
                self.travel_cnt = 0
                return
            self.travel_cnt += 1
            if self.travel_cnt == TRAVEL_CYCLES:
                self.travel_cnt = 0
                self.floor += 1 if self.dir == UP else -1
                self.just_arrived = True

        elif self.mode == "parked":
            # serve this floor : passengers out, matching hall call picked up
            self.car_req.discard(self.floor)
            calls = self.hall_up if self.dir == UP else self.hall_dn
            if self.floor in calls:
                calls.discard(self.floor)
                served.append((self.dir, self.floor))
            self.dwell_cnt = min(self.dwell_cnt + 1, DWELL_CYCLES)
            if self.dwell_cnt >= DWELL_CYCLES and not self.door_forced:   # dwell over, door closed
                d, o = self.dir, self.opposite(self.dir)
                if self.car_ahead(d) or (not self.car_ahead(o) and self.hall_ahead(d)):
                    self._move(d)                                 # work ahead -> leave directly
                else:
                    self.mode = "deciding"                        # reverse / opposite call / idle

        elif self.mode == "deciding":
            d, o = self.dir, self.opposite(self.dir)
            if self.floor in self.car_req or self.hall_here(d):
                self._park(events, now)                          # re-open here
            elif self.door_forced:
                pass                                             # door open : wait here
            elif self.car_ahead(d):
                self._move(d)                                    # passengers ahead
            elif self.car_ahead(o):
                self.dir = o                                     # passengers behind -> reverse
            elif self.hall_ahead(d):
                self._move(d)                                    # waiting calls ahead
            elif self.hall_here(o):
                self.dir = o                                     # opposite call here
                self._park(events, now)
            elif self.hall_ahead(o):
                self.dir = o                                     # waiting calls behind -> reverse
            else:
                self.mode = "idle"                               # no work


# --------------------------------------------------------------------------
# the whole system : two cars + hall-call dispatcher
# --------------------------------------------------------------------------
class ElevatorRefModel:

    def __init__(self):
        self.cars = [Car(0), Car(1)]
        self.pending_up = {}     # floor -> owner car (pending UP hall calls)
        self.pending_dn = {}     # floor -> owner car (pending DOWN hall calls)
        self.stops = []          # (cycle, car, floor)
        self.now = 0

    # ---------------- dispatcher ----------------
    @staticmethod
    def cost(status, floor, call_dir):
        """smaller = better car. status = (floor, is_idle, dir, pending) of a car
        pending = number of hall calls this car already owns and has not served"""
        c_floor, idle, c_dir, pending = status
        dist = abs(c_floor - floor)
        if idle:
            return dist
        on_the_way = (c_dir == call_dir) and (
            (c_dir == UP and floor >= c_floor) or (c_dir == DOWN and floor <= c_floor))
        return dist if on_the_way else dist + FLOORS + pending   # busy / going away -> penalty + load

    def _assign(self, status, floor, call_dir):
        c0 = self.cost(status[0], floor, call_dir)
        c1 = self.cost(status[1], floor, call_dir)
        return 1 if c1 < c0 else 0                         # tie -> car 0

    # ---------------- one clock cycle ----------------
    def step(self, presses=()):
        """advance one cycle. presses = list of (kind, car, floor) pressed this cycle"""
        # door forced open / released from this cycle (seen by the cars this cycle)
        for kind, car, _ in presses:
            if kind in ("DOOR_ON", "DOOR_OFF"):
                self.cars[car].door_forced = (kind == "DOOR_ON")
        presses = [p for p in presses if p[0] not in ("DOOR_ON", "DOOR_OFF")]

        # 0) reset held low this cycle : everything cleared, nothing moves
        if any(kind == "RESET" for kind, _, _ in presses):
            for c in self.cars:
                c.reset()
            self.pending_up.clear()
            self.pending_dn.clear()
            self.now += 1
            return

        # car status seen by the dispatcher (before the cars move this cycle)
        # pending = owned, not yet served hall calls (the RTL counts the registered
        # hall_up_r/hall_dn_r of its owner, i.e. the value before this clock edge)
        status = [(c.floor, c.mode == "idle", c.dir, len(c.hall_up) + len(c.hall_dn))
                  for c in self.cars]

        # cars that are parked (door open) at the start of this cycle
        parked_at = [c.floor if c.mode == "parked" else None for c in self.cars]

        # 1) cars act on the requests they already have
        served = [[], []]
        for c in self.cars:
            c.step(self.now, self.stops, served[c.idx])

        # 2) served hall calls are removed from the pending lists
        for c in self.cars:
            for d, f in served[c.idx]:
                (self.pending_up if d == UP else self.pending_dn).pop(f, None)

        # 3) new button presses are registered (seen by the cars next cycle)
        #    a hall press for a call that is being served right now (car parked
        #    there, same direction) is absorbed by that service
        just_served = {(d, f) for lst in served for d, f in lst}
        for kind, car, floor in presses:
            if (kind == "HALL_UP" and (UP, floor) in just_served) or \
               (kind == "HALL_DOWN" and (DOWN, floor) in just_served):
                continue
            if kind == "CAR_REQ":
                self.cars[car].car_req.add(floor)
            elif kind == "HALL_UP" and floor != FLOORS - 1 and floor not in self.pending_up:
                owner = self._assign(status, floor, UP)
                self.pending_up[floor] = owner
                self.cars[owner].hall_up.add(floor)
            elif kind == "HALL_DOWN" and floor != 0 and floor not in self.pending_dn:
                owner = self._assign(status, floor, DOWN)
                self.pending_dn[floor] = owner
                self.cars[owner].hall_dn.add(floor)

        # 4) a car button for the floor where that car is parked with the door
        #    open is already satisfied (the passenger is there) -> ignore it
        for c in self.cars:
            if parked_at[c.idx] is not None:
                c.car_req.discard(parked_at[c.idx])

        self.now += 1

    def idle(self):
        """True when both cars are idle and no request of any kind is left"""
        return (all(c.mode == "idle" and not c.car_req for c in self.cars)
                and not self.pending_up and not self.pending_dn)

    # ---------------- run a whole scenario ----------------
    def run(self, stimulus, extra_cycles=5000):
        """stimulus = list of (cycle, kind, car, floor). Returns the stop list."""
        by_cycle = {}
        for cyc, kind, car, floor in stimulus:
            by_cycle.setdefault(cyc, []).append((kind, car, floor))
        last = max(by_cycle) if by_cycle else 0
        while self.now <= last + extra_cycles:
            self.step(by_cycle.get(self.now, []))
            if self.now > last and self.idle():
                break
        return self.stops


# --------------------------------------------------------------------------
# file helpers + comparison
# --------------------------------------------------------------------------
def read_lines(path):
    with open(path) as fh:
        for line in fh:
            line = line.split("#", 1)[0].strip()
            if line:
                yield line.split()


def read_stimulus(path):
    return [(int(c), k, int(car), int(f)) for c, k, car, f in read_lines(path)]


def read_stops(path):
    return [(int(c), int(car), int(f)) for c, car, f in read_lines(path)]


def per_car(stops):
    return {car: [f for _, c, f in stops if c == car] for car in (0, 1)}


def compare(expected, actual):
    """compare the ORDER of stops of each car. Returns True if they match."""
    exp, act = per_car(expected), per_car(actual)
    ok = True
    for car in (0, 1):
        if exp[car] == act[car]:
            print(f"PASS car {car}: {exp[car]}")
        else:
            ok = False
            print(f"FAIL car {car}:\n   expected {exp[car]}\n   actual   {act[car]}")
    return ok


def main(argv):
    if len(argv) < 2:
        print(__doc__)
        return 1
    stim = read_stimulus(argv[1])
    expected = ElevatorRefModel().run(stim)
    if len(argv) == 2:
        for cyc, car, floor in expected:
            print(f"{cyc} {car} {floor}")
        return 0
    actual = read_stops(argv[2])
    return 0 if compare(expected, actual) else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv))