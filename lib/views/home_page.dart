import 'package:flutter/material.dart';
import 'flight_booking.dart';

enum TripType { roundTrip, oneWay, multiCity }

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with TickerProviderStateMixin {
  late TabController _tabController;

  final TextEditingController _fromController = TextEditingController();
  final TextEditingController _toController = TextEditingController();

  DateTime? _departureDate;
  DateTime? _returnDate;

  List<Map<String, dynamic>> multiCitySegments = [
    {'from': '', 'to': '', 'departureDate': null, 'arrivalDate': null}
  ];

  int adultTravellers = 1;
  int childrenTravellers = 0;
  String travelClass = "Economy";

  TripType tripType = TripType.roundTrip;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);

    // FIXED - removed invalid navigation inside initState
    _tabController.addListener(() {
      setState(() {
        tripType = TripType.values[_tabController.index];
      });
    });
  }

  // Format date helper
  String _formatDate(DateTime? date) {
    if (date == null) return "";
    return "${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
  }

  // Build query to send to FlightBooking
  List<Map<String, dynamic>> _buildQuery() {
    if (tripType == TripType.multiCity) {
      return multiCitySegments.map((seg) {
        return {
          'from': seg['from'],
          'to': seg['to'],
          'date': _formatDate(seg['departureDate']),
        };
      }).toList();
    }

    return [
      {
        "from": _fromController.text,
        "to": _toController.text,
        "date": _formatDate(_departureDate),
      }
    ];
  }

  // Multi-city date picker
  Future<void> _pickDate(BuildContext context,
      {required bool isDeparture, int? index}) async {
    DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime(2024),
      firstDate: DateTime(2024),
      lastDate: DateTime(2100),
    );

    if (picked != null) {
      setState(() {
        if (tripType == TripType.multiCity && index != null) {
          if (isDeparture) {
            multiCitySegments[index]['departureDate'] = picked;
          } else {
            multiCitySegments[index]['arrivalDate'] = picked;
          }
        } else {
          if (isDeparture) {
            _departureDate = picked;
          } else {
            _returnDate = picked;
          }
        }
      });
    }
  }

  // Search button - FIXED
  void _search() {
    final query = _buildQuery();

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => FlightBooking(
          multiCityQuery: query,
          filters: {
            'class': travelClass,
            'passengers':
                (adultTravellers + childrenTravellers).toString(),
          },
        ),
      ),
    );
  }

  // Show traveller picker
  void _showTravellerPicker() {
    int tempAdults = adultTravellers;
    int tempChildren = childrenTravellers;

    showDialog(
      context: context,
      builder: (_) {
        return AlertDialog(
          title: const Text("Select Travellers"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Adults"),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove),
                        onPressed: () => setState(() {
                          if (tempAdults > 1) tempAdults--;
                        }),
                      ),
                      Text(tempAdults.toString()),
                      IconButton(
                        icon: const Icon(Icons.add),
                        onPressed: () =>
                            setState(() => tempAdults++),
                      ),
                    ],
                  )
                ],
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Children"),
                  Row(
                    children: [
                      IconButton(
                        icon: const Icon(Icons.remove),
                        onPressed: () => setState(() {
                          if (tempChildren > 0) tempChildren--;
                        }),
                      ),
                      Text(tempChildren.toString()),
                      IconButton(
                        icon: const Icon(Icons.add),
                        onPressed: () =>
                            setState(() => tempChildren++),
                      ),
                    ],
                  )
                ],
              ),
            ],
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text("Cancel")),
            ElevatedButton(
                onPressed: () {
                  setState(() {
                    adultTravellers = tempAdults;
                    childrenTravellers = tempChildren;
                  });
                  Navigator.pop(context);
                },
                child: const Text("OK"))
          ],
        );
      },
    );
  }

  // Add Multi-city Segment - FIXED (removed invalid navigation)
  void _addMultiCitySegment() {
    setState(() {
      multiCitySegments.add({
        'from': '',
        'to': '',
        'departureDate': null,
        'arrivalDate': null
      });
    });
  }

  // UI STARTS
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F8FC),

      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 1,
        centerTitle: true,
        title: Padding(
          padding: const EdgeInsets.only(right:250.0),
          child: const Text(
            "Travel.com",
            style: TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 22,
                color: Color(0xFF04296E)),
          ),
        ),
      ),

      body: Column(
        children: [
          _buildTopBanner(),
          _buildTabBar(),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildRoundTripTab(),
                _buildOneWayTab(),
                _buildMultiCityTab(),
              ],
            ),
          ),
        ],
      ),

      bottomNavigationBar: _buildSearchButton(),
    );
  }

  Widget _buildTopBanner() {
    return SizedBox(
      height: 180,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.asset("assets/flight1.jpg", fit: BoxFit.cover),
          Container(
            color: Colors.black.withOpacity(0.3),
            alignment: Alignment.center,
            child: const Text(
              "Explore the world with us",
              style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF04296E)),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildTabBar() {
    return Container(
      color: Colors.white,
      child: TabBar(
        controller: _tabController,
        indicatorColor: const Color(0xFF04296E),
        labelColor: const Color(0xFF04296E),
        unselectedLabelColor: Colors.grey,
        labelStyle: const TextStyle( fontSize:20 ,fontWeight: FontWeight.bold),
        tabs: const [
          Tab(text: "Round-trip"),
          Tab(text: "One-way"),
          Tab(text: "Multi-city"),
        ],
      ),
    );
  }

  Widget _buildSearchButton() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: SizedBox(
        height: 55,
        child: ElevatedButton(
          onPressed: _search,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF04296E),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
          child: const Text(
            "Search Flights",
            style:
                TextStyle(fontSize: 20, fontWeight: FontWeight.normal, color: Colors.white),
          ),
        ),
      ),
    );
  }

  // ------------------- TABS ----------------------

  Widget _buildRoundTripTab() {
    return _buildFormContent(
      children: [
        _buildAirportRow(),
        const SizedBox(height: 16),
        _buildDateRow(),
        const SizedBox(height: 16),
        _buildTravellersAndClass(),
      ],
    );
  }

  Widget _buildOneWayTab() {
    return _buildFormContent(
      children: [
        _buildAirportRow(),
        const SizedBox(height: 16),
        _buildSingleDateButton(),
        const SizedBox(height: 16),
        _buildTravellersAndClass(),
      ],
    );
  }

  Widget _buildMultiCityTab() {
    return _buildFormContent(
      children: [
        ListView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: multiCitySegments.length,
          itemBuilder: (_, index) {
            var seg = multiCitySegments[index];
            return Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextFormField(
                        initialValue: seg['from'],
                        onChanged: (v) =>
                            seg['from'] = v.toUpperCase(),
                        decoration: InputDecoration(
                          labelText: "From",
                          prefixIcon: const Icon(Icons.flight_takeoff),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: TextFormField(
                        initialValue: seg['to'],
                        onChanged: (v) => seg['to'] = v.toUpperCase(),
                        decoration: InputDecoration(
                          labelText: "To",
                          prefixIcon: const Icon(Icons.flight_land),
                          border: OutlineInputBorder(
                              borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            _pickDate(context, isDeparture: true, index: index),
                        icon: const Icon(Icons.calendar_month),
                        label: Text(
                          seg['departureDate'] != null
                              ? _formatDate(seg['departureDate'])
                              : "Departure Date",
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: () =>
                            _pickDate(context, isDeparture: false, index: index),
                        icon: const Icon(Icons.calendar_today),
                        label: Text(
                          seg['arrivalDate'] != null
                              ? _formatDate(seg['arrivalDate'])
                              : "Arrival Date",
                        ),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () {
                        setState(() => multiCitySegments.removeAt(index));
                      },
                    ),
                  ],
                ),
                const Divider(),
              ],
            );
          },
        ),
        const SizedBox(height: 10),
        ElevatedButton.icon(
          onPressed: _addMultiCitySegment,
          icon: const Icon(Icons.add),
          label: const Text("Add Flight"),
        ),
      ],
    );
  }

  // ------------------ WIDGET HELPERS -------------------

  Widget _buildFormContent({required List<Widget> children}) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(children: children),
    );
  }

  Widget _buildAirportRow() {
    return Row(
      children: [
        Expanded(child: _airportField(_fromController, "From")),
        const SizedBox(width: 12),
        Expanded(child: _airportField(_toController, "To")),
      ],
    );
  }

  Widget _airportField(TextEditingController c, String label) {
    return TextFormField(
      controller: c,
      textCapitalization: TextCapitalization.characters,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: const Icon(Icons.flight_takeoff),
        border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  Widget _buildDateRow() {
    return Row(
      children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () =>
                _pickDate(context, isDeparture: true),
            icon: const Icon(Icons.calendar_month),
            label: Text(
                _departureDate != null
                    ? _formatDate(_departureDate)
                    : "Departure"),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () =>
                _pickDate(context, isDeparture: false),
            icon: const Icon(Icons.calendar_month),
            label: Text(
                _returnDate != null
                    ? _formatDate(_returnDate)
                    : "Return"),
          ),
        ),
      ],
    );
  }

  Widget _buildSingleDateButton() {
    return OutlinedButton.icon(
      onPressed: () =>
          _pickDate(context, isDeparture: true),
      icon: const Icon(Icons.calendar_today),
      label: Text(
          _departureDate != null
              ? _formatDate(_departureDate)
              : "Departure Date"),
    );
  }

  Widget _buildTravellersAndClass() {
    return Column(
      children: [
        GestureDetector(
          onTap: _showTravellerPicker,
          child: Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
            decoration: BoxDecoration(
              border: Border.all(color: Colors.grey),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              "$adultTravellers Adult(s), $childrenTravellers Child(ren) • Total: ${adultTravellers + childrenTravellers}",
              style:
                  const TextStyle(fontSize: 16, color: Color(0xFF04296E)),
            ),
          ),
        ),
        DropdownButtonFormField<String>(
          value: travelClass,
          decoration: InputDecoration(
              labelText: "Class",
              border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12))),
          items: const [
            DropdownMenuItem(value: "Economy", child: Text("Economy", style: TextStyle(fontSize: 16, color: Color(0xFF04296E), fontWeight: FontWeight.bold),)),
            DropdownMenuItem(value: "Business", child: Text("Business", style: TextStyle(fontSize: 16, color: Color(0xFF04296E), fontWeight: FontWeight.bold),)),
            DropdownMenuItem(value: "First", child: Text("First", style: TextStyle(fontSize: 16, color: Color(0xFF04296E), fontWeight: FontWeight.bold),)),
          ],
          onChanged: (v) => setState(() => travelClass = v!),
        ),
      ],
    );
  }
}
