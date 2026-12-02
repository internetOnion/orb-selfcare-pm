# journey

The Journey page (#39), opened by tapping the Journey card on Home. It is a page, not a tab.

- `journey_routes.dart`: `/journey`, full screen outside the tab shell like a Need's page. Back returns to Home.
- `journey_screen.dart`: `JourneyScreen`. A list, not a drawn map: every Stop in route order on a vertical line, from `journeyRouteProvider` (`lib/data/journey/journey_route.dart`). Reached Stops show a small photo (a plain tile until the real photos land, #41) and "Visited"; the current Stop says "You are here" beside the Companion; later Stops show only their name. A card at the bottom says "Next: <Stop>, N Energy to go", or "ready to travel" once the bar is full. There is no Travel button: a Trip starts only on Home (ADR 0001).

TalkBack reads the Stops as the items of one list, in order: "Wat Phnom, visited", "Royal Palace, next, 15 Energy to go", "National Museum, not reached yet". Each Stop's place is in words and in its marker's shape, never colour alone. Nothing animates.

The Trip (#36) adds its state to the bottom card's `switch` ("On the way to <Stop>, arrives around <time>") and a route status for the Stop the Companion is travelling to, so the Companion can be drawn on the line between the two Stops. Tapping a Stop is #40.
