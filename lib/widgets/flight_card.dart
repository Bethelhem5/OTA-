import 'package:flutter/material.dart';
import '../views/flight.dart';

class FlightCard extends StatelessWidget {
  final Flight flight;

  const FlightCard({super.key, required this.flight});

  // Convert "HH:mm" or "HH:mm:ss" to "h:mm AM/PM"
  String _formatTime(String time) {
    try {
      final parts = time.split(':');
      int hour = int.parse(parts[0]);
      final minute = parts[1];
      final ampm = hour >= 12 ? 'PM' : 'AM';
      hour = hour % 12 == 0 ? 12 : hour % 12;
      return '$hour:$minute $ampm';
    } catch (e) {
      return time;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 3,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            // Airline Logo
            Image.network(
              'https://content.airhex.com/content/logos/airlines_${flight.logoCode.toLowerCase()}_64_64.png',
              width: 50,
              height: 50,
              errorBuilder: (context, error, stackTrace) =>
                  const Icon(Icons.flight, size: 50),
            ),
            const SizedBox(width: 12),

            // Flight Info
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Airline name and flight number
                  Text(
                    flight.airline,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                  Text(
                    'Flight: ${flight.flightNumber}',
                    style: TextStyle(color: Colors.grey.shade600),
                  ),
                  const SizedBox(height: 8),

                  // Departure & Arrival times
                  Row(
                    children: [
                      Icon(Icons.flight_takeoff,
                          size: 18, color: Colors.blueGrey.shade700),
                      const SizedBox(width: 4),
                      Text(
                        _formatTime(flight.departureTime),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(width: 8),
                      const Icon(Icons.arrow_forward,
                          size: 16, color: Colors.grey),
                      const SizedBox(width: 8),
                      Text(
                        _formatTime(flight.arrivalTime),
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),

                  // Duration & Stops (safe conversion to String)
                 
                ],
              ),
            ),

            // Price
            if (flight.price != null)
              Text(
                '\$${flight.price!.toStringAsFixed(0)}',
                style:
                    const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
          ],
        ),
      ),
    );
  }
}
