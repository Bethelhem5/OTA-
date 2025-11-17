import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';

class FlightBooking extends StatefulWidget {
  final List<Map<String, dynamic>> multiCityQuery;
  final Map<String, String> filters;

  const FlightBooking({
    super.key,
    required this.multiCityQuery,
    required this.filters,
  });

  @override
  State<FlightBooking> createState() => _FlightBookingState();
}

class _FlightBookingState extends State<FlightBooking> {
  bool isLoading = true;
  String? errorMessage;
  List<Map<String, dynamic>> flights = [];
  List<Map<String, dynamic>> displayedFlights = [];

  String? sortOption; // new sort option
  int? filterStops; // new stops filter
  String? filterCarrier;

  static const String apiBase = 'http://localhost:5000';

  @override
  void initState() {
    super.initState();
    fetchFlights();
  }

  Future<void> fetchFlights() async {
    setState(() {
      isLoading = true;
      errorMessage = null;
      flights = [];
      displayedFlights = [];
    });

    try {
      final List<Map<String, dynamic>> allFlights = [];

      for (final segment in widget.multiCityQuery) {
        final from = Uri.encodeComponent('${segment['from'] ?? ''}');
        final to = Uri.encodeComponent('${segment['to'] ?? ''}');
        final date = Uri.encodeComponent('${segment['date'] ?? ''}');

        final query = <String, String>{
          'from': from,
          'to': to,
          'date': date,
        };

        widget.filters.forEach((k, v) {
          if (v.trim().isNotEmpty) query[k] = Uri.encodeComponent(v);
        });

        final sb = StringBuffer('$apiBase/api/flights?');
        final entries = query.entries.map((e) => '${e.key}=${e.value}').toList();
        sb.write(entries.join('&'));
        final url = sb.toString();

        debugPrint('Calling: $url');

        final response = await http.get(Uri.parse(url)).timeout(const Duration(seconds: 12));

        if (response.statusCode == 200) {
          final decoded = json.decode(response.body);
          final rawList = decoded is List ? decoded : (decoded['flights'] ?? []);
          if (rawList is List) {
            for (final item in rawList) {
              if (item is Map<String, dynamic>) {
                allFlights.add(item);
              } else if (item is Map) {
                allFlights.add(Map<String, dynamic>.from(item));
              }
            }
          }
        } else {
          throw Exception('API returned ${response.statusCode}: ${response.reasonPhrase}');
        }
      }

      final filtered = _applyClientFilters(allFlights);

      setState(() {
        flights = filtered;
        displayedFlights = List.from(filtered); // initially all flights displayed
        isLoading = false;
      });
    } catch (e) {
      debugPrint('FetchFlights error: $e');
      setState(() {
        isLoading = false;
        errorMessage = e.toString();
      });
    }
  }

  List<Map<String, dynamic>> _applyClientFilters(List<Map<String, dynamic>> list) {
    final result = <Map<String, dynamic>>[];
    final maxPriceRaw = widget.filters['maxPrice'];
    num? maxPrice;
    if (maxPriceRaw != null && maxPriceRaw.isNotEmpty) {
      maxPrice = num.tryParse(maxPriceRaw);
    }

    for (final m in list) {
      if (maxPrice != null) {
        final priceRaw = m['price']?.toString();
        final priceNum = priceRaw != null ? num.tryParse(priceRaw) : null;
        if (priceNum == null || priceNum > maxPrice) continue;
      }
      final carrierFilter = widget.filters['carrier'];
      if (carrierFilter != null && carrierFilter.isNotEmpty) {
        final cc = (m['carrierCode'] ?? m['carrier'] ?? '').toString();
        if (cc.toUpperCase() != carrierFilter.toUpperCase()) continue;
      }
      result.add(m);
    }
    return result;
  }

  void _applySortAndFilter() {
    List<Map<String, dynamic>> temp = List.from(flights);

    // Apply stops filter
    if (filterStops != null) {
      temp = temp.where((f) {
        final stops = f['stops'] is int ? f['stops'] : (int.tryParse(f['stops']?.toString() ?? '') ?? 0);
        return stops == filterStops;
      }).toList();
    }
    

    // Apply sorting
    if (sortOption != null) {
      if (sortOption == 'Price ↑') {
        temp.sort((a, b) => (a['price'] ?? 0).compareTo(b['price'] ?? 0));
      } else if (sortOption == 'Price ↓') {
        temp.sort((a, b) => (b['price'] ?? 0).compareTo(a['price'] ?? 0));
      } else if (sortOption == 'Stops ↑') {
  temp.sort((a, b) {
  
    final aTimeStr = a['arrivalTime'] ?? a['arrTime'] ?? a['time'] ?? '';
    final bTimeStr = b['arrivalTime'] ?? b['arrTime'] ?? b['time'] ?? '';

    // Parse to DateTime; fallback to epoch start if invalid
    final aTime = DateTime.tryParse('${a['date']} $aTimeStr') ?? DateTime.fromMillisecondsSinceEpoch(0);
    final bTime = DateTime.tryParse('${b['date']} $bTimeStr') ?? DateTime.fromMillisecondsSinceEpoch(0);

    return aTime.compareTo(bTime);
  });
}

    }

    setState(() {
      displayedFlights = temp;
    });
  }

  String _formatPrice(dynamic price) {
    if (price == null) return '—';
    final n = price is num ? price : num.tryParse(price.toString());
    if (n == null) return '—';
    final f = NumberFormat.simpleCurrency(decimalDigits: 0);
    return f.format(n);
  }

  String _extractTime(Map<String, dynamic> flight) {
    final t = flight['time'] ??
        flight['departureTime'] ??
        flight['depTime'] ??
        flight['departure'] ??
        '';
    return t.toString();
  }

  Widget buildFlightCard(Map<String, dynamic> flight) {
    final flightNumber = (flight['flightNumber'] ?? flight['id'] ?? '').toString();
    final carrierName = (flight['carrier'] ?? flight['carrierName'] ?? '').toString();
    final carrierCode = (flight['carrierCode'] ?? flight['carrier_code'] ?? '').toString();
    final from = (flight['from'] ?? '').toString();
    final to = (flight['to'] ?? '').toString();
    final date = (flight['date'] ?? '').toString();
    final time = _extractTime(flight);
    final priceText = _formatPrice(flight['price']);
    final carrierLogo = (flight['carrierLogo'] ?? flight['logo'] ?? '').toString();
    final stops = flight['stops'] is int ? flight['stops'] : (int.tryParse(flight['stops']?.toString() ?? '') ?? 0);
    final stopsText = stops == 0 ? 'Direct' : '$stops stop${stops > 1 ? 's' : ''}';
    final logoUrl = (carrierLogo.isNotEmpty) ? carrierLogo : 'https://logos.skyscnr.com/images/airlines/favicon/${carrierCode.toLowerCase()}.png';

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => _showFlightDetails(flight),
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Row(children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.network(
                logoUrl,
                width: 64,
                height: 48,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) {
                  return Container(
                    width: 64,
                    height: 48,
                    color: Colors.grey.shade200,
                    alignment: Alignment.center,
                    child: Text(carrierCode.isNotEmpty ? carrierCode : '?'),
                  );
                },
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$time · $date',
                    style: const TextStyle(fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${carrierName.isNotEmpty ? carrierName : carrierCode} · ${flightNumber.isNotEmpty ? flightNumber : ''}',
                    style: TextStyle(color: Colors.grey.shade700),
                  ),
                  const SizedBox(height: 6),
                  Text(stopsText, style: TextStyle(color: stops == 0 ? Colors.green : Colors.orange)),
                  const SizedBox(height: 6),
                  Text('Route: $from → $to', style: const TextStyle(fontSize: 12)),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(priceText, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                
              ],
            ),
          ]),
        ),
      ),
    );
  }

  void _showFlightDetails(Map<String, dynamic> flight) {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        final carrierName = (flight['carrier'] ?? flight['carrierName'] ?? '').toString();
        final carrierCode = (flight['carrierCode'] ?? flight['carrier_code'] ?? '').toString();
        final flightNumber = (flight['flightNumber'] ?? flight['id'] ?? '').toString();
        final from = (flight['from'] ?? '').toString();
        final to = (flight['to'] ?? '').toString();
        final date = (flight['date'] ?? '').toString();
        final time = _extractTime(flight);
        final priceText = _formatPrice(flight['price']);
        final logo = (flight['carrierLogo'] ?? flight['logo'] ?? '').toString();

        return Padding(
          padding: const EdgeInsets.all(16.0),
          child: Wrap(
            runSpacing: 12,
            children: [
              Row(children: [
                if (logo.isNotEmpty)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(logo, width: 72, height: 48, fit: BoxFit.cover, errorBuilder: (_, __, ___) => const SizedBox.shrink()),
                  ),
                const SizedBox(width: 12),
                Text('$carrierName ${carrierCode.isNotEmpty ? '· $carrierCode' : ''}', style: Theme.of(context).textTheme.titleLarge),
              ]),
              Text('Flight: $flightNumber'),
              Text('Route: $from → $to'),
              Text('Date: $date  ·  Time: $time'),
              if (priceText != '—') Text('Price: $priceText'),
              const SizedBox(height: 8),
              ElevatedButton(onPressed: () => Navigator.pop(context), child: const Text('Close')),
            ],
          ),
        );
      },
    );
  }

  Future<void> _onRefresh() async {
    await fetchFlights();
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.multiCityQuery.isNotEmpty
        ? '${widget.multiCityQuery[0]['from'] ?? ''} → ${widget.multiCityQuery[0]['to'] ?? ''}'
        : 'Flight Results';

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : errorMessage != null
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      const Text('Failed to load flights.', textAlign: TextAlign.center, style: TextStyle(fontSize: 18)),
                      const SizedBox(height: 8),
                      Text(errorMessage!, textAlign: TextAlign.center, style: TextStyle(color: Colors.grey.shade700)),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(onPressed: fetchFlights, icon: const Icon(Icons.refresh), label: const Text('Retry')),
                    ]),
                  ),
                )
              : RefreshIndicator(
                  onRefresh: _onRefresh,
                  child: Column(
                    children: [
                      // === FILTER & SORT UI ===
                      Padding(
                        padding: const EdgeInsets.all(8.0),
                        child: Row(
                          children: [
                            // Stops filter
                          
                            const SizedBox(width: 16),
                            // Sort
                            DropdownButton<String>(
                              hint: const Text('Sort' , style: TextStyle(color: Color(0xFF04296E),  
                              fontWeight: FontWeight.bold,fontSize:20), 
                          
                              ),
                              icon: const Icon(Icons.sort),
                             
                              value: sortOption,
                              items: const [
                                DropdownMenuItem(value: 'Price ↑', child: Text('Price ↑')),
                                DropdownMenuItem(value: 'Price ↓', child: Text('Price ↓')),
                              ],
                              onChanged: (v) {
                                setState(() {
                                  sortOption = v;
                                  _applySortAndFilter();
                                });
                              },
                            ),
                          ],
                        ),
                      ),
                      Expanded(
                        child: ListView.builder(
                          padding: const EdgeInsets.only(top: 12, bottom: 24),
                          itemCount: displayedFlights.length,
                          itemBuilder: (c, i) => buildFlightCard(displayedFlights[i]),
                        ),
                      ),
                    ],
                  ),
                ),
    );
  }
}
