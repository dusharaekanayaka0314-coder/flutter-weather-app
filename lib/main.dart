import 'dart:async';

import 'package:flutter/material.dart';

import 'services/weather_service.dart';

void main() {
  runApp(const WeatherApp());
}

class WeatherApp extends StatelessWidget {
  const WeatherApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Weather App',
      theme: ThemeData(useMaterial3: true, fontFamily: 'Roboto'),
      home: const WeatherHomePage(),
    );
  }
}

class WeatherHomePage extends StatefulWidget {
  const WeatherHomePage({super.key});

  @override
  State<WeatherHomePage> createState() => _WeatherHomePageState();
}

class _WeatherHomePageState extends State<WeatherHomePage> {
  final WeatherService weatherService = WeatherService();
  final TextEditingController searchController = TextEditingController();

  Timer? _debounce;
  Map<String, dynamic>? weatherData;
  List<Map<String, dynamic>> suggestions = [];

  String cityName = 'Colombo';
  String countryName = 'Sri Lanka';
  double latitude = 6.9271;
  double longitude = 79.8612;

  bool isLoading = false;
  bool isSearching = false;
  String? errorMessage;

  @override
  void initState() {
    super.initState();
    fetchWeather(latitude: latitude, longitude: longitude);
  }

  Future<void> fetchWeather({
    required double latitude,
    required double longitude,
  }) async {
    setState(() {
      isLoading = true;
      errorMessage = null;
    });

    try {
      final result = await weatherService.getWeather(
        latitude: latitude,
        longitude: longitude,
      );

      if (!mounted) return;

      setState(() {
        weatherData = result;
        isLoading = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        isLoading = false;
        errorMessage = 'Unable to load weather data. Please try again.';
      });
    }
  }

  void onSearchChanged(String value) {
    _debounce?.cancel();

    if (value.trim().length < 2) {
      setState(() {
        suggestions = [];
        isSearching = false;
      });
      return;
    }

    _debounce = Timer(const Duration(milliseconds: 500), () {
      searchCitySuggestions(value.trim());
    });
  }

  Future<void> searchCitySuggestions(String query) async {
    setState(() {
      isSearching = true;
    });

    try {
      final results = await weatherService.searchCity(query);

      if (!mounted) return;

      // Ignore results from an older search
      if (searchController.text.trim().toLowerCase() != query.toLowerCase()) {
        return;
      }

      setState(() {
        suggestions = results;
        isSearching = false;
      });
    } catch (e) {
      if (!mounted) return;

      setState(() {
        suggestions = [];
        isSearching = false;
      });
    }
  }

  Future<void> selectCity(Map<String, dynamic> city) async {
    final selectedLatitude = (city['latitude'] as num).toDouble();
    final selectedLongitude = (city['longitude'] as num).toDouble();
    final selectedCity = city['name'] ?? 'Unknown City';
    final selectedCountry = city['country'] ?? '';

    _debounce?.cancel();

    setState(() {
      cityName = selectedCity;
      countryName = selectedCountry;
      latitude = selectedLatitude;
      longitude = selectedLongitude;
      searchController.text = selectedCity;
      suggestions = [];
      errorMessage = null;
    });

    FocusScope.of(context).unfocus();

    await fetchWeather(
      latitude: selectedLatitude,
      longitude: selectedLongitude,
    );
  }

  String getWeatherDescription(int code) {
    if (code == 0) return 'Clear Sky';
    if (code == 1) return 'Mainly Clear';
    if (code == 2) return 'Partly Cloudy';
    if (code == 3) return 'Overcast';

    if (code == 45 || code == 48) {
      return 'Foggy';
    }

    if (code >= 51 && code <= 57) {
      return 'Drizzle';
    }

    if (code >= 61 && code <= 67) {
      return 'Rainy';
    }

    if (code >= 71 && code <= 77) {
      return 'Snowy';
    }

    if (code >= 80 && code <= 82) {
      return 'Rain Showers';
    }

    if (code >= 85 && code <= 86) {
      return 'Snow Showers';
    }

    if (code >= 95) {
      return 'Thunderstorm';
    }

    return 'Unknown';
  }

  IconData getWeatherIcon(int code) {
    if (code == 0) {
      return Icons.wb_sunny_rounded;
    }

    if (code == 1 || code == 2) {
      return Icons.wb_cloudy_rounded;
    }

    if (code == 3) {
      return Icons.cloud_rounded;
    }

    if (code == 45 || code == 48) {
      return Icons.foggy;
    }

    if (code >= 51 && code <= 67) {
      return Icons.water_drop_rounded;
    }

    if (code >= 71 && code <= 86) {
      return Icons.ac_unit_rounded;
    }

    if (code >= 95) {
      return Icons.thunderstorm_rounded;
    }

    return Icons.cloud_rounded;
  }

  String formatTemperature(dynamic value) {
    if (value == null) return '--°';

    return '${(value as num).round()}°';
  }

  List<Map<String, dynamic>> getHourlyForecast() {
    if (weatherData == null) return [];

    final hourly = weatherData!['hourly'];

    final times = List<dynamic>.from(hourly['time']);
    final temperatures = List<dynamic>.from(hourly['temperature_2m']);
    final weatherCodes = List<dynamic>.from(hourly['weather_code']);
    final rainProbabilities = List<dynamic>.from(
      hourly['precipitation_probability'],
    );

    // Use the searched city's local time, not the device time
    final now = DateTime.parse(weatherData!['current']['time']);
    final currentHour = DateTime(now.year, now.month, now.day, now.hour);

    final List<Map<String, dynamic>> forecast = [];

    for (int i = 0; i < times.length; i++) {
      final forecastTime = DateTime.parse(times[i]);

      if (forecastTime.isBefore(currentHour)) {
        continue;
      }

      forecast.add({
        'time': forecastTime,
        'temperature': temperatures[i],
        'weatherCode': weatherCodes[i],
        'rain': rainProbabilities[i],
      });

      if (forecast.length == 24) {
        break;
      }
    }

    return forecast;
  }

  String getDateText(String time) {
    const days = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    final date = DateTime.parse(time);

    return '${days[date.weekday - 1]}, ${date.day} ${months[date.month - 1]} ${date.year}';
  }

  Widget buildWeatherDetail(IconData icon, String title, String value) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1B2947),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.white70, size: 25),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(color: Colors.white60, fontSize: 13),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget buildHourlyCard(Map<String, dynamic> item) {
    final DateTime time = item['time'];
    final int code = (item['weatherCode'] as num).toInt();

    final String hour = time.hour == 0
        ? '12 AM'
        : time.hour < 12
        ? '${time.hour} AM'
        : time.hour == 12
        ? '12 PM'
        : '${time.hour - 12} PM';

    return Container(
      width: 82,
      margin: const EdgeInsets.only(right: 12),
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF1B2947),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Text(
            hour,
            style: const TextStyle(color: Colors.white70, fontSize: 12),
          ),
          const SizedBox(height: 14),
          Icon(getWeatherIcon(code), color: Colors.orangeAccent, size: 27),
          const SizedBox(height: 14),
          Text(
            formatTemperature(item['temperature']),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${item['rain']}% rain',
            style: const TextStyle(color: Colors.white54, fontSize: 10),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _debounce?.cancel();
    searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final current = weatherData?['current'];
    final daily = weatherData?['daily'];
    final hourlyForecast = getHourlyForecast();

    final int currentWeatherCode = current == null
        ? 0
        : (current['weather_code'] as num).toInt();

    return Scaffold(
      backgroundColor: const Color(0xFF101B35),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(
                    Icons.cloud_rounded,
                    color: Colors.orangeAccent,
                    size: 30,
                  ),
                  SizedBox(width: 10),
                  Text(
                    'Weather App',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 23,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 25),

              TextField(
                controller: searchController,
                onChanged: onSearchChanged,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(
                  hintText: 'Search any city...',
                  hintStyle: const TextStyle(color: Colors.white54),
                  prefixIcon: const Icon(Icons.search, color: Colors.white70),
                  suffixIcon: isSearching
                      ? const Padding(
                          padding: EdgeInsets.all(14),
                          child: SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.orangeAccent,
                            ),
                          ),
                        )
                      : IconButton(
                          icon: const Icon(Icons.clear, color: Colors.white70),
                          onPressed: () {
                            searchController.clear();

                            setState(() {
                              suggestions = [];
                            });
                          },
                        ),
                  filled: true,
                  fillColor: const Color(0xFF1B2947),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),

              if (suggestions.isNotEmpty)
                Container(
                  margin: const EdgeInsets.only(top: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1B2947),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: suggestions.map((city) {
                      final name = city['name'] ?? '';
                      final admin = city['admin1'] ?? '';
                      final country = city['country'] ?? '';

                      final locationDetails = [
                        if (admin.toString().isNotEmpty) admin,
                        if (country.toString().isNotEmpty) country,
                      ].join(', ');

                      return ListTile(
                        leading: const Icon(
                          Icons.location_on_outlined,
                          color: Colors.orangeAccent,
                        ),
                        title: Text(
                          name.toString(),
                          style: const TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: Text(
                          locationDetails,
                          style: const TextStyle(color: Colors.white60),
                        ),
                        onTap: () {
                          selectCity(city);
                        },
                      );
                    }).toList(),
                  ),
                ),

              const SizedBox(height: 28),

              Row(
                children: [
                  const Icon(
                    Icons.location_on,
                    color: Colors.orangeAccent,
                    size: 22,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      '$cityName, $countryName',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 19,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),

              if (!isLoading && errorMessage == null && current != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6, left: 28),
                  child: Text(
                    getDateText(current['time']),
                    style: const TextStyle(color: Colors.white60, fontSize: 14),
                  ),
                ),

              const SizedBox(height: 25),

              if (isLoading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(40),
                    child: CircularProgressIndicator(
                      color: Colors.orangeAccent,
                    ),
                  ),
                )
              else if (errorMessage != null)
                Center(
                  child: Column(
                    children: [
                      const Icon(
                        Icons.error_outline,
                        color: Colors.redAccent,
                        size: 45,
                      ),
                      const SizedBox(height: 12),
                      Text(
                        errorMessage!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(color: Colors.white70),
                      ),
                      const SizedBox(height: 15),
                      ElevatedButton(
                        onPressed: () {
                          fetchWeather(
                            latitude: latitude,
                            longitude: longitude,
                          );
                        },
                        child: const Text('Try Again'),
                      ),
                    ],
                  ),
                )
              else if (current != null && daily != null) ...[
                Center(
                  child: Column(
                    children: [
                      Icon(
                        getWeatherIcon(currentWeatherCode),
                        color: Colors.orangeAccent,
                        size: 85,
                      ),
                      const SizedBox(height: 10),
                      Text(
                        formatTemperature(current['temperature_2m']),
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 70,
                          fontWeight: FontWeight.w300,
                        ),
                      ),
                      Text(
                        getWeatherDescription(currentWeatherCode),
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 19,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        'Feels like ${formatTemperature(current['apparent_temperature'])}',
                        style: const TextStyle(
                          color: Colors.white54,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1B2947),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Column(
                        children: [
                          const Text(
                            'Maximum',
                            style: TextStyle(color: Colors.white60),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            formatTemperature(daily['temperature_2m_max'][0]),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 23,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      Container(width: 1, height: 45, color: Colors.white24),
                      Column(
                        children: [
                          const Text(
                            'Minimum',
                            style: TextStyle(color: Colors.white60),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            formatTemperature(daily['temperature_2m_min'][0]),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 23,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 30),

                const Text(
                  'Weather Details',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 15),

                GridView.count(
                  crossAxisCount: 2,
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                  childAspectRatio: 1.35,
                  children: [
                    buildWeatherDetail(
                      Icons.water_drop_rounded,
                      'Humidity',
                      '${current['relative_humidity_2m']}%',
                    ),
                    buildWeatherDetail(
                      Icons.air_rounded,
                      'Wind Speed',
                      '${current['wind_speed_10m']} km/h',
                    ),
                    buildWeatherDetail(
                      Icons.thermostat_rounded,
                      'Feels Like',
                      formatTemperature(current['apparent_temperature']),
                    ),
                    buildWeatherDetail(
                      getWeatherIcon(currentWeatherCode),
                      'Condition',
                      getWeatherDescription(currentWeatherCode),
                    ),
                  ],
                ),

                const SizedBox(height: 30),

                const Text(
                  'Hourly Forecast',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                const SizedBox(height: 6),

                const Text(
                  'Weather forecast for the next 24 hours',
                  style: TextStyle(color: Colors.white54, fontSize: 13),
                ),

                const SizedBox(height: 15),

                if (hourlyForecast.isNotEmpty)
                  SizedBox(
                    height: 185,
                    child: ListView.builder(
                      scrollDirection: Axis.horizontal,
                      itemCount: hourlyForecast.length,
                      itemBuilder: (context, index) {
                        return buildHourlyCard(hourlyForecast[index]);
                      },
                    ),
                  )
                else
                  const Text(
                    'Hourly forecast is not available.',
                    style: TextStyle(color: Colors.white60),
                  ),

                const SizedBox(height: 30),

                const Center(
                  child: Text(
                    'Weather data by Open-Meteo',
                    style: TextStyle(color: Colors.white38, fontSize: 12),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
