import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:qr_flutter/qr_flutter.dart';

const String apiBaseUrl = 'http://100.122.122.78:8000/api';

const Color primaryBlue = Color(0xFF2563EB);
const Color darkBlue = Color(0xFF1D4ED8);
const Color navyColor = Color(0xFF1E3A8A);
const Color backgroundColor = Color(0xFFF5F8FC);

// Real parking-facility photographs from online photography sources.
// These are illustrative parking photos, not claimed to be photos of the
// specific customer-listed parking location. Internet access is required.
const List<String> parkingPhotoUrls = [
  'https://r6.pickpik.com/path/836/913/261/multi-storey-car-park-parking-park-level-park-9ad0c3b5501693f291acf29ab797d00d.jpg',
  'https://ortamboairportparking.com/assets/service-long-term-BzgFgQwa.jpg',
  'https://images.squarespace-cdn.com/content/v1/65fca21d554c8530533cb5e4/0af0a797-06d8-4110-a2c2-777f2413cbe1/75476448_l_normal_none.jpg?format=1500w',
  'https://mblogthumb-phinf.pstatic.net/MjAyNDAzMjNfMTI3/MDAxNzExMjAzMzA4MzA2.fCA_Ps0En1YwCbXLSr7ZOaTThR_6HzfGVrn7ZNkB5jMg.cTg4RSkgttKovNCWwlMdfGEthAC61No_hb7RRcXhOoQg.JPEG/output_3314292410.jpg?type=w800',
];

// Location-specific Kathmandu parking photographs.
// Tinkune: a parking courtyard shown in a property listing near Annapurna Post.
// Durbar Marg: real Hotel Annapurna parking photographs published by Capital Nepal.
// Nepal Commerce Campus: official Tribhuvan University campus photograph.
const String tinkuneParkingPhotoUrl =
    'https://jimmalgroup.com/media/property_images/watermarked_17f4e4.jpeg';
const String durbarMargParkingPhotoUrl =
    'https://www.capitalnepal.com/uploads/posts/annapurna_parking_21677666833.jpg';
const String campusParkingPhotoUrl =
    'https://portal.tu.edu.np/medias/IMG_4109_2023_08_18_10_29_38.jpg';

// Actual underground vehicle-parking photograph at Dharahara, Sundhara, Kathmandu.
// Source: Nepal Live Today (January 2024).
const String sundharaParkingPhotoUrl =
    'https://i0.wp.com/www.nepallivetoday.com/wp-content/uploads/2024/01/dharahara-parking.jpg?fit=1200%2C800&ssl=1';

String parkingPhotoForLocation(Map<String, dynamic> location) {
  final details = '${valueOf(location['name'])} ${valueOf(location['address'])}'
      .toLowerCase();

  if (details.contains('sundhara') || details.contains('new road')) {
    return sundharaParkingPhotoUrl;
  }
  if (details.contains('durbar') || details.contains('hotel annapurna')) {
    return durbarMargParkingPhotoUrl;
  }
  if (details.contains('tinkune') ||
      details.contains('annapurna post') ||
      details.contains('annapurna tower')) {
    return tinkuneParkingPhotoUrl;
  }
  if (details.contains('commerce') ||
      details.contains('ncc') ||
      details.contains('minbhawan') ||
      details.contains('min bhawan')) {
    return campusParkingPhotoUrl;
  }
  return campusParkingPhotoUrl;
}

String? authToken;
Map<String, dynamic>? loggedInUser;

Map<String, dynamic> asMap(dynamic value) =>
    value is Map ? Map<String, dynamic>.from(value) : {};
List<dynamic> asList(dynamic value) => value is List ? value : [];
String valueOf(dynamic value, [String fallback = '']) =>
    value?.toString() ?? fallback;

String formatBookingDate(dynamic value) {
  if (value == null || value.toString().trim().isEmpty) return '-';
  try {
    final raw = value.toString().trim();
    final date = DateTime.parse(raw.length >= 10 ? raw.substring(0, 10) : raw);
    const months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${date.day.toString().padLeft(2, '0')} ${months[date.month - 1]} ${date.year}';
  } catch (_) {
    return value.toString();
  }
}

String formatBookingTime(dynamic value) {
  if (value == null || value.toString().trim().isEmpty) return '-';
  try {
    var raw = value.toString().trim();
    // API values may be either HH:mm:ss or a full ISO date-time.
    if (raw.contains('T')) raw = raw.split('T').last;
    if (raw.contains(' ')) raw = raw.split(' ').last;
    final parts = raw.split(':');
    if (parts.length < 2) return value.toString();
    final hour = int.parse(parts[0]);
    final minute = int.parse(parts[1]);
    final period = hour >= 12 ? 'PM' : 'AM';
    final displayHour = hour % 12 == 0 ? 12 : hour % 12;
    return '$displayHour:${minute.toString().padLeft(2, '0')} $period';
  } catch (_) {
    return value.toString();
  }
}

String money(dynamic value) {
  final amount = double.tryParse(valueOf(value, '0')) ?? 0;
  return 'Rs. ${amount.toStringAsFixed(2)}';
}

// One shared client so connections can be reused between requests.
final http.Client apiClient = http.Client();

// Reads give up after this long instead of spinning forever. Writes have no
// limit, so a slow booking or payment is never reported as failed by mistake.
const Duration apiReadTimeout = Duration(seconds: 30);

Future<http.Response> apiRequest(
  String endpoint, {
  String method = 'GET',
  Map<String, dynamic>? body,
}) async {
  final headers = {
    'Accept': 'application/json',
    'Content-Type': 'application/json',
    if (authToken != null) 'Authorization': 'Bearer $authToken',
  };
  final uri = Uri.parse('$apiBaseUrl$endpoint');
  switch (method) {
    case 'POST':
      return apiClient.post(uri, headers: headers, body: jsonEncode(body ?? {}));
    case 'PUT':
      return apiClient.put(uri, headers: headers, body: jsonEncode(body ?? {}));
    case 'DELETE':
      return apiClient.delete(uri, headers: headers);
    default:
      return apiClient.get(uri, headers: headers).timeout(apiReadTimeout);
  }
}

Map<String, dynamic> decodeResponse(http.Response response) {
  try {
    return asMap(jsonDecode(response.body));
  } catch (_) {
    return {};
  }
}

String errorMessage(http.Response response) {
  final data = decodeResponse(response);
  if (data['message'] != null) return data['message'].toString();
  if (data['errors'] is Map) {
    final errors = asMap(data['errors']);
    if (errors.isNotEmpty) {
      final first = errors.values.first;
      if (first is List && first.isNotEmpty) return first.first.toString();
      return valueOf(first);
    }
  }
  return 'Something went wrong. Please try again.';
}

// -----------------------------------------------------------------------------
// PAGED LISTS
// -----------------------------------------------------------------------------

const int apiPageSize = 50;

String pagedEndpoint(String endpoint, [int page = 1]) =>
    '$endpoint?per_page=$apiPageSize&page=$page';

/// A server list that is downloaded one page at a time.
class PagedList {
  PagedList(this.endpoint, this.listKey);

  final String endpoint;
  final String listKey;

  List<dynamic> items = [];
  int total = 0;
  bool hasMore = false;
  bool failed = false;
  Future<bool>? _pending;
  int _page = 1;
  int _generation = 0;

  /// Replaces the contents with the first page.
  void reset(Map<String, dynamic> data) {
    _generation++;
    _pending = null;
    failed = false;
    _page = 1;
    items = asList(data[listKey]);
    total = int.tryParse(valueOf(data['total'])) ?? items.length;
    hasMore = data['has_more'] == true;
  }

  /// Appends the next page. Returns false if there was nothing to change.
  /// Callers that arrive while a page is loading share that same request.
  Future<bool> loadMore() {
    if (!hasMore) return Future.value(false);
    return _pending ??= _fetchNextPage();
  }

  Future<bool> _fetchNextPage() async {
    failed = false;
    final generation = _generation;
    try {
      final response = await apiRequest(pagedEndpoint(endpoint, _page + 1));
      // The list was refreshed while waiting, so this page is out of date.
      if (generation != _generation) return false;
      if (response.statusCode != 200) {
        failed = true;
        return true;
      }
      final data = decodeResponse(response);
      final seen = items.map((item) => asMap(item)['id']).toSet();
      items = [
        ...items,
        ...asList(data[listKey]).where((item) => !seen.contains(asMap(item)['id'])),
      ];
      total = int.tryParse(valueOf(data['total'])) ?? items.length;
      hasMore = data['has_more'] == true;
      _page++;
      return true;
    } catch (_) {
      if (generation != _generation) return false;
      failed = true;
      return true;
    } finally {
      if (generation == _generation) _pending = null;
    }
  }
}

/// The last row of a paged list: asks for the next page when it is built.
class LoadMoreFooter extends StatefulWidget {
  final PagedList list;
  final VoidCallback onChanged;

  const LoadMoreFooter({super.key, required this.list, required this.onChanged});

  @override
  State<LoadMoreFooter> createState() => _LoadMoreFooterState();
}

class _LoadMoreFooterState extends State<LoadMoreFooter> {
  @override
  void initState() {
    super.initState();
    if (!widget.list.failed) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _load());
    }
  }

  Future<void> _load() async {
    if (!mounted) return;
    final changed = await widget.list.loadMore();
    if (changed && mounted) widget.onChanged();
  }

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: widget.list.failed
              ? TextButton(
                  onPressed: () {
                    setState(() => widget.list.failed = false);
                    _load();
                  },
                  child: const Text('Could not load more. Tap to retry.'),
                )
              : const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
        ),
      );
}

/// A ListView that builds the rows of a paged list only as they scroll into view.
Widget pagedListView({
  required EdgeInsets padding,
  required List<Widget> header,
  required PagedList list,
  required Widget Function(Map<String, dynamic> item) itemBuilder,
  required VoidCallback onChanged,
  Widget? empty,
}) {
  final items = list.items;
  final footer = items.isEmpty
      ? empty
      : list.hasMore
          ? LoadMoreFooter(
              key: ValueKey('${list.endpoint}:${items.length}'),
              list: list,
              onChanged: onChanged,
            )
          : null;
  return ListView.builder(
    padding: padding,
    itemCount: header.length + items.length + (footer == null ? 0 : 1),
    itemBuilder: (context, index) {
      if (index < header.length) return header[index];
      final row = index - header.length;
      return row < items.length ? itemBuilder(asMap(items[row])) : footer!;
    },
  );
}

/// Width in physical pixels to decode a cover photo at, so large originals are
/// not held in memory at full size. The height term keeps tall boxes sharp.
int photoCacheWidth(BuildContext context, double boxHeight) {
  final logical = math.max(MediaQuery.sizeOf(context).width, boxHeight * 1.8);
  return (logical * MediaQuery.devicePixelRatioOf(context)).round();
}

// -----------------------------------------------------------------------------
// FORM VALIDATION HELPERS
// -----------------------------------------------------------------------------

bool isValidEmail(String email) {
  final value = email.trim().toLowerCase();

  final emailRegex = RegExp(
    r'^[a-z0-9]+([._%+-][a-z0-9]+)*@[a-z0-9-]+(\.[a-z0-9-]+)*\.[a-z]{2,}$',
  );

  if (!emailRegex.hasMatch(value)) {
    return false;
  }

  // Reject the commonly mistyped .con ending.
  if (value.endsWith('.con')) {
    return false;
  }

  return true;
}

bool isValidFullName(String name) {
  final parts = name.trim().split(RegExp(r'\s+'));
  if (parts.length < 2) return false;

  final validPart = RegExp(
    r"^[\p{L}][\p{L}'.-]*$",
    unicode: true,
  );

  return parts.every((part) => validPart.hasMatch(part));
}

String? passwordValidationMessage(String password) {
  if (password.length < 8) {
    return 'Password must contain at least 8 characters.';
  }
  if (!RegExp(r'[A-Z]').hasMatch(password)) {
    return 'Password must contain an uppercase letter.';
  }
  if (!RegExp(r'[a-z]').hasMatch(password)) {
    return 'Password must contain a lowercase letter.';
  }
  if (!RegExp(r'[0-9]').hasMatch(password)) {
    return 'Password must contain a number.';
  }
  if (!RegExp(r'[^A-Za-z0-9]').hasMatch(password)) {
    return 'Password must contain a symbol (e.g. @, #, !).';
  }
  return null;
}

void main() => runApp(const ParkingApp());

class ParkingApp extends StatelessWidget {
  const ParkingApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Centralized Parking',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.light,
        colorScheme: ColorScheme.fromSeed(
          seedColor: primaryBlue,
          brightness: Brightness.light,
          primary: primaryBlue,
          surface: Colors.white,
        ),
        scaffoldBackgroundColor: backgroundColor,
        visualDensity: VisualDensity.standard,
        appBarTheme: const AppBarTheme(
          backgroundColor: Colors.white,
          foregroundColor: Color(0xFF172B4D),
          surfaceTintColor: Colors.white,
          elevation: 0,
          centerTitle: false,
          titleTextStyle: TextStyle(
            color: Color(0xFF172B4D),
            fontSize: 18,
            fontWeight: FontWeight.w800,
            letterSpacing: .1,
          ),
          iconTheme: IconThemeData(color: Color(0xFF344563)),
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          surfaceTintColor: Colors.white,
          elevation: 0,
          margin: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.all(Radius.circular(18)),
            side: BorderSide(color: Color(0xFFE7EDF5)),
          ),
        ),
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
          hintStyle: const TextStyle(color: Color(0xFF8794A8), fontSize: 13),
          labelStyle: const TextStyle(color: Color(0xFF52627A), fontSize: 13),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFDCE4EF)),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFDCE4EF)),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: primaryBlue, width: 1.6),
          ),
          errorBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: const BorderSide(color: Color(0xFFDC5454)),
          ),
        ),
        elevatedButtonTheme: ElevatedButtonThemeData(
          style: ElevatedButton.styleFrom(
            backgroundColor: primaryBlue,
            foregroundColor: Colors.white,
            elevation: 0,
            minimumSize: const Size(0, 48),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
          ),
        ),
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: OutlinedButton.styleFrom(
            foregroundColor: primaryBlue,
            minimumSize: const Size(0, 44),
            side: const BorderSide(color: Color(0xFFCAD8F2)),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
            textStyle: const TextStyle(fontWeight: FontWeight.w700),
          ),
        ),
        textButtonTheme: TextButtonThemeData(
          style: TextButton.styleFrom(foregroundColor: primaryBlue),
        ),
        dividerTheme: const DividerThemeData(
          color: Color(0xFFE9EEF5),
          thickness: 1,
          space: 1,
        ),
      ),
      home: const WelcomeScreen(),
    );
  }
}

void openRoleDashboard(BuildContext context) {
  final role = valueOf(loggedInUser?['role'], 'customer').toLowerCase();
  Widget screen;
  if (role == 'operator') {
    screen = const OperatorDashboard();
  } else if (role == 'super_admin') {
    screen = const SuperAdminNoticeScreen();
  } else {
    screen = const CustomerDashboard();
  }
  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (_) => screen),
    (_) => false,
  );
}

Future<void> performLogout(BuildContext context) async {
  // Revoke the token in the background so the screen changes immediately.
  // apiRequest reads the token before its first await, so clearing it is safe.
  unawaited(
    apiRequest('/logout', method: 'POST').then<void>((_) {}).catchError((_) {}),
  );
  authToken = null;
  loggedInUser = null;
  if (!context.mounted) return;
  Navigator.pushAndRemoveUntil(
    context,
    MaterialPageRoute(builder: (_) => const WelcomeScreen()),
    (_) => false,
  );
}

// -----------------------------------------------------------------------------
// WELCOME
// -----------------------------------------------------------------------------

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  static final String _parkingPhoto =
    parkingPhotoUrls[0];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FC),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          height: 44,
                          width: 44,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE7EFFF),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: const Icon(Icons.local_parking_rounded,
                              color: primaryBlue, size: 27),
                        ),
                        const SizedBox(width: 11),
                        const Text(
                          'PARK EASY',
                          style: TextStyle(
                            color: Color(0xFF183153),
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 1.4,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 25),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(26),
                      child: SizedBox(
                        height: constraints.maxHeight < 700 ? 235 : 285,
                        width: double.infinity,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.network(
                              _parkingPhoto,
                              fit: BoxFit.cover,
                              cacheWidth: photoCacheWidth(context, 285),
                              loadingBuilder: (context, child, progress) =>
                                  progress == null
                                      ? child
                                      : Container(
                                          color: const Color(0xFFDCE8F8),
                                          alignment: Alignment.center,
                                          child: const CircularProgressIndicator(
                                              color: primaryBlue),
                                        ),
                              errorBuilder: (context, error, stack) =>
                                  Container(
                                color: const Color(0xFFDCE8F8),
                                alignment: Alignment.center,
                                child: const Icon(
                                  Icons.local_parking_rounded,
                                  size: 100,
                                  color: primaryBlue,
                                ),
                              ),
                            ),
                            DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.black.withOpacity(0.02),
                                    Colors.black.withOpacity(0.68),
                                  ],
                                ),
                              ),
                            ),
                            Positioned(
                              left: 20,
                              right: 20,
                              bottom: 22,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 7),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity(0.2),
                                      borderRadius: BorderRadius.circular(30),
                                      border: Border.all(
                                          color: Colors.white.withOpacity(0.45)),
                                    ),
                                    child: const Text(
                                      'SMART PARKING MADE SIMPLE',
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: 10,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: 1.1,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  const Text(
                                    'Your parking,\none easy place.',
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: 29,
                                      height: 1.12,
                                      fontWeight: FontWeight.w900,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 27),
                    const Text(
                      'Centralized Parking',
                      style: TextStyle(
                        color: Color(0xFF172B4D),
                        fontSize: 27,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 9),
                    const Text(
                      'Find nearby parking, choose your preferred slot, and reserve it in just a few steps.',
                      style: TextStyle(
                        color: Color(0xFF65748B),
                        fontSize: 15,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: const [
                        _WelcomeFeature(
                            icon: Icons.search_rounded, label: 'Find parking'),
                        SizedBox(width: 10),
                        _WelcomeFeature(
                            icon: Icons.event_available_rounded,
                            label: 'Book a slot'),
                        SizedBox(width: 10),
                        _WelcomeFeature(
                            icon: Icons.qr_code_2_rounded, label: 'Digital pass'),
                      ],
                    ),
                    const SizedBox(height: 28),
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton.icon(
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(
                              builder: (_) => const LoginScreen()),
                        ),
                        icon: const Icon(Icons.arrow_forward_rounded),
                        label: const Text('Get Started',
                            style: TextStyle(
                                fontSize: 16, fontWeight: FontWeight.w800)),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: primaryBlue,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16)),
                          elevation: 2,
                        ),
                      ),
                    ),
                    const SizedBox(height: 13),
                    const Center(
                      child: Text(
                        'Convenient • Secure • Time-saving',
                        style: TextStyle(
                            color: Color(0xFF8A97A9), fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _WelcomeFeature extends StatelessWidget {
  final IconData icon;
  final String label;
  const _WelcomeFeature({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 5),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFE4EAF3)),
        ),
        child: Column(
          children: [
            Icon(icon, color: primaryBlue, size: 22),
            const SizedBox(height: 6),
            Text(label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    color: Color(0xFF40516A),
                    fontSize: 10,
                    fontWeight: FontWeight.w700)),
          ],
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// LOGIN
// -----------------------------------------------------------------------------

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  bool loading = false;
  bool hidePassword = true;

  Future<void> login() async {
    final email = emailController.text.trim();
    final password = passwordController.text;

    if (email.isEmpty || password.isEmpty) {
      showMessage(context, 'Please enter email and password.');
      return;
    }

    if (!isValidEmail(email)) {
      showMessage(context, 'Please enter a valid email address.');
      return;
    }

    setState(() => loading = true);
    try {
      final response = await apiRequest('/login', method: 'POST', body: {
        'email': email.toLowerCase(),
        'password': password,
      });
      final data = decodeResponse(response);
      if (response.statusCode == 200 && data['token'] != null) {
        authToken = data['token'].toString();
        loggedInUser = asMap(data['user']);
        if (!mounted) return;
        openRoleDashboard(context);
      } else if (mounted) {
        showMessage(context, errorMessage(response));
      }
    } catch (_) {
      if (mounted) showMessage(context, 'Connection error. Check Laravel server.');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    emailController.dispose();
    passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Login')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(25),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Icon(Icons.local_parking_rounded, size: 65, color: primaryBlue),
            const SizedBox(height: 20),
            const Text('Welcome Back!', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
            const Text('Login to continue.', style: TextStyle(color: Colors.grey)),
            const SizedBox(height: 35),
            TextField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email Address', prefixIcon: Icon(Icons.email_outlined), border: OutlineInputBorder()),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: passwordController,
              obscureText: hidePassword,
              decoration: InputDecoration(
                labelText: 'Password',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  icon: Icon(hidePassword ? Icons.visibility : Icons.visibility_off),
                  onPressed: () => setState(() => hidePassword = !hidePassword),
                ),
                border: const OutlineInputBorder(),
              ),
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ForgotPasswordScreen())),
                child: const Text('Forgot Password?'),
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: loading ? null : login,
                child: loading ? const CircularProgressIndicator(color: Colors.white) : const Text('Login'),
              ),
            ),
            const SizedBox(height: 15),
            Center(
              child: TextButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const RegisterScreen())),
                child: const Text("Don't have an account? Sign Up"),
              ),
            ),
          ]),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// FORGOT PASSWORD
// -----------------------------------------------------------------------------

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});
  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final emailController = TextEditingController();
  bool loading = false;

  Future<void> sendResetLink() async {
    final email = emailController.text.trim();
    if (email.isEmpty || !email.contains('@') || !email.contains('.')) {
      showMessage(context, 'Please enter a valid email address.');
      return;
    }
    setState(() => loading = true);
    try {
      final response = await apiRequest('/forgot-password', method: 'POST', body: {'email': email});
      final data = decodeResponse(response);
      if (response.statusCode == 200 && (data['success'] == true || data['status'] != null)) {
        if (mounted) showMessage(context, valueOf(data['message'], 'Password reset link sent to your email.'));
      } else if (mounted) {
        showMessage(context, errorMessage(response));
      }
    } catch (_) {
      if (mounted) showMessage(context, 'Connection error. Check Laravel server.');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    emailController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Forgot Password')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Center(child: Icon(Icons.lock_reset, size: 75, color: primaryBlue)),
            const SizedBox(height: 22),
            const Text('Reset Your Password', style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),
            const Text('Enter the email address linked to your account. We will send you a password reset link.',
                style: TextStyle(color: Colors.grey, height: 1.5)),
            const SizedBox(height: 25),
            TextField(
              controller: emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(labelText: 'Email Address', prefixIcon: Icon(Icons.email_outlined), border: OutlineInputBorder()),
            ),
            const SizedBox(height: 22),
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: loading ? null : sendResetLink,
                child: loading ? const CircularProgressIndicator(color: Colors.white) : const Text('Send Reset Link'),
              ),
            ),
            Center(child: TextButton(onPressed: () => Navigator.pop(context), child: const Text('Back to Login'))),
          ]),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// CUSTOMER REGISTRATION
// -----------------------------------------------------------------------------

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});
  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final nameController = TextEditingController();
  final emailController = TextEditingController();
  final passwordController = TextEditingController();
  final confirmController = TextEditingController();
  bool loading = false;
  bool hidePassword = true;

  Future<void> register() async {
    final name = nameController.text.trim();
    final email = emailController.text.trim().toLowerCase();
    final password = passwordController.text;
    final confirm = confirmController.text;

    if (name.isEmpty || email.isEmpty || password.isEmpty || confirm.isEmpty) {
      showMessage(context, 'Please fill in all fields.');
      return;
    }

    if (!isValidFullName(name)) {
      showMessage(
        context,
        'Please enter your full name (at least two name parts).',
      );
      return;
    }

    if (!isValidEmail(email)) {
      showMessage(context, 'Please enter a valid email address.');
      return;
    }

    final passwordError = passwordValidationMessage(password);
    if (passwordError != null) {
      showMessage(context, passwordError);
      return;
    }

    if (password != confirm) {
      showMessage(context, 'Passwords do not match.');
      return;
    }

    setState(() => loading = true);
    try {
      final response = await apiRequest('/register', method: 'POST', body: {
        'name': name,
        'email': email,
        'password': password,
        'password_confirmation': confirm,
      });
      final data = decodeResponse(response);
      if ((response.statusCode == 200 || response.statusCode == 201) &&
          data['token'] != null) {
        authToken = data['token'].toString();
        loggedInUser = asMap(data['user']);
        if (!mounted) return;
        openRoleDashboard(context);
        showMessage(context, 'Account created successfully!');
      } else if (mounted) {
        showMessage(context, errorMessage(response));
      }
    } catch (_) {
      if (mounted) {
        showMessage(context, 'Connection error. Check Laravel server.');
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    passwordController.dispose();
    confirmController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Create Account')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(22),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.person_add_alt_1, size: 60, color: primaryBlue),
          const SizedBox(height: 15),
          const Text('Join Centralized Parking', style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          const Text('Create your customer account.', style: TextStyle(color: Colors.grey)),
          const SizedBox(height: 28),
          TextField(controller: nameController, decoration: const InputDecoration(labelText: 'Full Name', prefixIcon: Icon(Icons.person_outline), border: OutlineInputBorder())),
          const SizedBox(height: 16),
          TextField(controller: emailController, keyboardType: TextInputType.emailAddress, decoration: const InputDecoration(labelText: 'Email Address', prefixIcon: Icon(Icons.email_outlined), border: OutlineInputBorder())),
          const SizedBox(height: 16),
          TextField(
            controller: passwordController, obscureText: hidePassword,
            decoration: InputDecoration(labelText: 'Password', prefixIcon: const Icon(Icons.lock_outline),
              suffixIcon: IconButton(onPressed: () => setState(() => hidePassword = !hidePassword), icon: Icon(hidePassword ? Icons.visibility : Icons.visibility_off)),
              border: const OutlineInputBorder()),
          ),
          const SizedBox(height: 16),
          TextField(controller: confirmController, obscureText: hidePassword, decoration: const InputDecoration(labelText: 'Confirm Password', prefixIcon: Icon(Icons.lock_reset), border: OutlineInputBorder())),
          const SizedBox(height: 25),
          SizedBox(width: double.infinity, height: 52, child: ElevatedButton(
            onPressed: loading ? null : register,
            child: loading ? const CircularProgressIndicator(color: Colors.white) : const Text('Create Account'),
          )),
          Center(child: TextButton(onPressed: () => Navigator.pop(context), child: const Text('Already have an account? Login'))),
        ]),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// CUSTOMER DASHBOARD
// -----------------------------------------------------------------------------

class CustomerDashboard extends StatefulWidget {
  const CustomerDashboard({super.key});
  @override
  State<CustomerDashboard> createState() => _CustomerDashboardState();
}

class _CustomerDashboardState extends State<CustomerDashboard> {
  List<dynamic> locations = [];
  bool loading = true;
  String searchText = '';
  int selectedTab = 0;

  @override
  void initState() {
    super.initState();
    loadLocations();
  }

  Future<void> loadLocations() async {
    if (mounted) setState(() => loading = true);
    try {
      final response = await apiRequest('/parking-locations');
      if (response.statusCode == 200) {
        final data = decodeResponse(response);
        if (mounted) setState(() => locations = asList(data['locations']));
      } else if (mounted) { showMessage(context, errorMessage(response)); }
    } catch (_) { if (mounted) showMessage(context, 'Could not connect to the server.'); }
    finally { if (mounted) setState(() => loading = false); }
  }

  Future<void> logout() => performLogout(context);

  void openProfile() => Navigator.push(context, MaterialPageRoute(builder: (_) => ProfileScreen(onLogout: logout)));
  void openLocation(Map<String, dynamic> item) => Navigator.push(context,
    MaterialPageRoute(builder: (_) => ParkingLocationDetailsScreen(location: item)));

  @override
  Widget build(BuildContext context) {
    final name = valueOf(loggedInUser?['name'], 'Customer').split(' ').first;
    final filtered = locations.where((raw) {
      final item = asMap(raw); final q = searchText.toLowerCase();
      return valueOf(item['name']).toLowerCase().contains(q) || valueOf(item['address']).toLowerCase().contains(q);
    }).toList();
    return Theme(
      data: ThemeData.light().copyWith(
        scaffoldBackgroundColor: const Color(0xFFF5F8FC),
        colorScheme: const ColorScheme.light(primary: Color(0xFF2563EB), surface: Colors.white),
        appBarTheme: const AppBarTheme(backgroundColor: Colors.white, foregroundColor: Color(0xFF263449), elevation: 0),
      ),
      child: Scaffold(
        appBar: AppBar(title: const Text('PARKING', style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 2, color: Color(0xFF263449))),
          actions: [IconButton(onPressed: loadLocations, icon: const Icon(Icons.refresh_rounded))]),
        body: selectedTab == 1 ? const MyBookingsScreen()
          : RefreshIndicator(onRefresh: loadLocations, color: const Color(0xFF2563EB),
            child: ListView(padding: const EdgeInsets.fromLTRB(18, 8, 18, 26), children: [
              Text('Namaste, $name 👋', style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800, color: Color(0xFF263449))),
              const SizedBox(height: 7),
              const Text('Find your perfect parking space.', style: TextStyle(color: Color(0xFF75839A), fontSize: 14)),
              const SizedBox(height: 22),
              ClipRRect(borderRadius: BorderRadius.circular(24), child: SizedBox(height: 190, width: double.infinity,
                child: Stack(fit: StackFit.expand, children: [
                  Image.network(parkingPhotoUrls[1], fit: BoxFit.cover,
                    cacheWidth: photoCacheWidth(context, 190),
                    errorBuilder: (_, __, ___) => Container(color: const Color(0xFF2563EB), child: const Icon(Icons.local_parking_rounded, size: 80, color: Colors.white))),
                  Container(decoration: const BoxDecoration(gradient: LinearGradient(begin: Alignment.centerLeft, end: Alignment.centerRight,
                    colors: [Color(0xDD102A56), Color(0x552563EB), Colors.transparent]))),
                  Padding(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Text('PARK SMARTER', style: TextStyle(color: Color(0xFFBFDBFE), fontSize: 11, letterSpacing: 2, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 10), const Text('Your space.\nYour time.', style: TextStyle(fontSize: 27, height: 1.05, fontWeight: FontWeight.w900, color: Colors.white)),
                    const SizedBox(height: 9), const Text('Find and book a parking space easily.', style: TextStyle(color: Colors.white, fontSize: 12)),
                  ])),
                ]))),
              const SizedBox(height: 25),
              Row(children: [const Expanded(child: Text('Nearby Smart Lots', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800))),
                Text('${locations.length} locations', style: const TextStyle(color: Color(0xFF8491A5), fontSize: 11)),
              ]),
              const SizedBox(height: 8),
              TextField(onChanged: (v) => setState(() => searchText = v), style: const TextStyle(color: Color(0xFF263449)),
                decoration: InputDecoration(hintText: 'Search by location or address', hintStyle: const TextStyle(color: Color(0xFF8491A5)),
                  prefixIcon: const Icon(Icons.search, color: Color(0xFF0F9D8A)), filled: true, fillColor: Colors.white,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: const BorderSide(color: Color(0xFFE9EAED))))),
              const SizedBox(height: 14),
              if (loading) const Padding(padding: EdgeInsets.all(35), child: Center(child: CircularProgressIndicator(color: Color(0xFF2563EB))))
              else if (filtered.isEmpty) const Padding(padding: EdgeInsets.all(25), child: Center(child: Text('No parking locations found.', style: TextStyle(color: Colors.white60))))
              else ...filtered.map((raw) => ParkingLocationCard(location: asMap(raw), onTap: () => openLocation(asMap(raw)))),
            ])),
        bottomNavigationBar: BottomNavigationBar(backgroundColor: Colors.white, type: BottomNavigationBarType.fixed,
          currentIndex: selectedTab, selectedItemColor: const Color(0xFF2563EB), unselectedItemColor: const Color(0xFF8491A5), elevation: 10,
          onTap: (i) {
            if (i == 2) { openProfile(); return; }
            if (i == 1) {
              Navigator.push(context, MaterialPageRoute(builder: (_) => const MyBookingsScreen()));
              return;
            }
            setState(() => selectedTab = i);
          },
          items: const [BottomNavigationBarItem(icon: Icon(Icons.home_rounded), label: 'Home'),
            BottomNavigationBarItem(icon: Icon(Icons.local_parking_rounded), label: 'Bookings'),
            BottomNavigationBarItem(icon: Icon(Icons.account_circle_outlined), label: 'Profile')]),
      ));
  }
}

class ParkingLocationCard extends StatelessWidget {
  final Map<String, dynamic> location;
  final VoidCallback onTap;
  const ParkingLocationCard({super.key, required this.location, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final slots = valueOf(location['parking_slots_count'], '0');
    final locationPhoto = parkingPhotoForLocation(location);
    return Container(
      margin: const EdgeInsets.only(bottom: 17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE7EDF6)),
        boxShadow: const [BoxShadow(color: Color(0x100F2B50), blurRadius: 14, offset: Offset(0, 5))],
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        SizedBox(height: 145, width: double.infinity,
          child: Stack(fit: StackFit.expand, children: [
            Image.network(
              locationPhoto,
              fit: BoxFit.cover,
              cacheWidth: photoCacheWidth(context, 145),
              errorBuilder: (_, __, ___) => Container(color: const Color(0xFFDCE8F8),
                child: const Icon(Icons.local_parking_rounded, size: 58, color: Color(0xFF2563EB))),
            ),
            Positioned(left: 12, top: 12, child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(color: Colors.white.withOpacity(.94), borderRadius: BorderRadius.circular(20)),
              child: const Row(mainAxisSize: MainAxisSize.min, children: [
                Icon(Icons.verified_rounded, size: 14, color: Color(0xFF0F9D8A)),
                SizedBox(width: 5), Text('SMART PARKING', style: TextStyle(fontSize: 9, fontWeight: FontWeight.w900, color: Color(0xFF263449), letterSpacing: .7)),
              ]),
            )),
          ]),
        ),
        Padding(padding: const EdgeInsets.fromLTRB(16, 14, 16, 16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(valueOf(location['name'], 'Parking Location'), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Color(0xFF263449))),
          const SizedBox(height: 6),
          Row(children: [const Icon(Icons.location_on_outlined, color: Color(0xFF0F9D8A), size: 16), const SizedBox(width: 5),
            Expanded(child: Text(valueOf(location['address'], 'Address unavailable'), maxLines: 2, overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Color(0xFF737985), fontSize: 12)))]),
          const SizedBox(height: 13),
          Wrap(spacing: 7, runSpacing: 7, children: [
            _feature(Icons.local_parking_rounded, '$slots Slots'),
            _feature(Icons.qr_code_2_rounded, 'QR Pass'),
            _feature(Icons.directions_car_rounded, 'Bike • Scooter • Car'),
          ]),
          const SizedBox(height: 15),
          SizedBox(width: double.infinity, child: ElevatedButton.icon(
            onPressed: onTap,
            icon: const Icon(Icons.arrow_forward_rounded, size: 17),
            label: const Text('Explore Parking & Book', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF2563EB), foregroundColor: Colors.white,
              elevation: 0, padding: const EdgeInsets.symmetric(vertical: 13),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13))),
          )),
        ])),
      ]),
    );
  }

  Widget _feature(IconData icon, String label) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
    decoration: BoxDecoration(color: const Color(0xFFEFF6FF), borderRadius: BorderRadius.circular(9)),
    child: Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 13, color: const Color(0xFF2563EB)), const SizedBox(width: 5),
      Text(label, style: const TextStyle(color: Color(0xFF52627A), fontSize: 10, fontWeight: FontWeight.w600)),
    ]),
  );
}

class ParkingLocationDetailsScreen extends StatelessWidget {
  final Map<String, dynamic> location;
  const ParkingLocationDetailsScreen({super.key, required this.location});

  @override
  Widget build(BuildContext context) {
    final address = valueOf(location['address'], 'Address unavailable');
    return Theme(
      data: ThemeData.light().copyWith(
        scaffoldBackgroundColor: const Color(0xFFF5F8FC),
        colorScheme: const ColorScheme.light(primary: Color(0xFF2563EB), surface: Colors.white),
        appBarTheme: const AppBarTheme(backgroundColor: Colors.white, foregroundColor: Color(0xFF263449)),
      ),
      child: Scaffold(
        appBar: AppBar(title: const Text('PARKING DETAILS')),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 24),
          children: [
            Container(
              height: 150,
              decoration: BoxDecoration(
                color: const Color(0xFFEAFBF7),
                borderRadius: BorderRadius.circular(22),
              ),
              child: const Center(
                child: Icon(Icons.local_parking_rounded, color: Color(0xFF2563EB), size: 82),
              ),
            ),
            const SizedBox(height: 20),
            Text(valueOf(location['name'], 'Parking Location'),
                style: const TextStyle(fontSize: 27, fontWeight: FontWeight.w900, color: Color(0xFF263449))),
            const SizedBox(height: 7),
            Row(children: [
              const Icon(Icons.location_on_outlined, color: Color(0xFF0F9D8A)),
              const SizedBox(width: 6),
              Expanded(child: Text(address, style: const TextStyle(color: Color(0xFF737985)))),
            ]),
            const SizedBox(height: 23),
            const Text('PARKING RATES', style: TextStyle(fontWeight: FontWeight.w800, letterSpacing: 1.3)),
            const SizedBox(height: 10),
            _rateRow('Bike', 'Rs. 25 / hour', Icons.two_wheeler),
            _rateRow('Scooter', 'Rs. 25 / hour', Icons.electric_scooter),
            _rateRow('Car', 'Rs. 50 / hour', Icons.directions_car),
            const SizedBox(height: 22),
            SizedBox(
              height: 54,
              child: ElevatedButton.icon(
                onPressed: () => Navigator.push(context,
                    MaterialPageRoute(builder: (_) => ParkingSlotsScreen(location: location))),
                icon: const Icon(Icons.local_parking),
                label: const Text('VIEW AVAILABLE SLOTS'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF2563EB),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                  textStyle: const TextStyle(fontWeight: FontWeight.w900, letterSpacing: .5),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _rateRow(String title, String price, IconData icon) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border.all(color: const Color(0xFFEEEEF0)),
          borderRadius: BorderRadius.circular(13),
        ),
        child: Row(children: [
          Icon(icon, color: const Color(0xFF0F9D8A)),
          const SizedBox(width: 12),
          Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.w700))),
          Text(price, style: const TextStyle(fontWeight: FontWeight.w800)),
        ]),
      );
}

// -----------------------------------------------------------------------------
// PARKING SLOTS
// -----------------------------------------------------------------------------

class ParkingSlotsScreen extends StatefulWidget {
  final Map<String, dynamic> location;
  const ParkingSlotsScreen({super.key, required this.location});
  @override
  State<ParkingSlotsScreen> createState() => _ParkingSlotsScreenState();
}

class _ParkingSlotsScreenState extends State<ParkingSlotsScreen> {
  List<dynamic> slots = [];
  Map<String, dynamic>? selectedSlot;
  bool loading = true;

  static const Color availableColor = Color(0xFF159B68);
  static const Color selectedColor = Color(0xFF2864E8);
  static const Color bookedColor = Color(0xFFE05252);
  static const Color maintenanceColor = Color(0xFF929BAD);
  static const Color navyColor = Color(0xFF17294D);

  @override
  void initState() {
    super.initState();
    loadSlots();
  }

  Future<void> loadSlots() async {
    if (mounted) setState(() => loading = true);
    try {
      final response = await apiRequest(
        '/parking-locations/${widget.location['id']}/slots',
      );
      if (response.statusCode == 200) {
        final data = decodeResponse(response);
        if (mounted) {
          setState(() {
            slots = asList(data['slots']);
            selectedSlot = null;
          });
        }
      } else if (mounted) {
        showMessage(context, errorMessage(response));
      }
    } catch (_) {
      if (mounted) showMessage(context, 'Could not load parking slots.');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  List<Map<String, dynamic>> getSlots(String type) => slots
      .map((e) => asMap(e))
      .where((e) => valueOf(e['vehicle_type']).toLowerCase() == type)
      .toList();

  bool isSlotAvailable(Map<String, dynamic> slot) =>
      valueOf(slot['status'], 'available').toLowerCase() == 'available';

  Color slotColor(Map<String, dynamic> slot, bool isSelected) {
    if (isSelected) return selectedColor;
    final status = valueOf(slot['status'], 'available').toLowerCase();
    if (status == 'available') return availableColor;
    if (status == 'maintenance') return maintenanceColor;
    return bookedColor;
  }

  Widget legend(Color color, String label) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 10,
            height: 10,
            decoration: BoxDecoration(
              color: color,
              borderRadius: BorderRadius.circular(3),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              color: Color(0xFF65718A),
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      );

  Widget parkingAisle() => Container(
        margin: const EdgeInsets.only(top: 15, bottom: 13),
        height: 30,
        decoration: BoxDecoration(
          color: const Color(0xFF34445F),
          borderRadius: BorderRadius.circular(7),
        ),
        child: Row(
          children: [
            const SizedBox(width: 10),
            const Icon(Icons.arrow_forward, color: Colors.white70, size: 16),
            const SizedBox(width: 7),
            const Expanded(
              child: Text(
                'DRIVING AISLE',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  letterSpacing: 2.1,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            const Icon(Icons.arrow_forward, color: Colors.white70, size: 16),
            const SizedBox(width: 10),
          ],
        ),
      );

  Widget slotTile(Map<String, dynamic> slot) {
    final isSelected = selectedSlot?['id'] == slot['id'];
    final available = isSlotAvailable(slot);
    final color = slotColor(slot, isSelected);
    final status = valueOf(slot['status'], 'available').toLowerCase();
    final slotName = valueOf(slot['slot_number'], 'Slot');

    return Center(
      child: SizedBox(
        width: double.infinity,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          onTap: available
              ? () => setState(() => selectedSlot = slot)
              : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 170),
            height: 82,
            padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 7),
            decoration: BoxDecoration(
              color: color.withOpacity(isSelected ? 1 : 0.09),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: color,
                width: isSelected ? 2.2 : 1.25,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: selectedColor.withOpacity(0.20),
                        blurRadius: 9,
                        offset: const Offset(0, 3),
                      ),
                    ]
                  : [],
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  isSelected
                      ? Icons.check_circle_rounded
                      : status == 'available'
                          ? Icons.local_parking_rounded
                          : status == 'maintenance'
                              ? Icons.build_circle_outlined
                              : Icons.block_rounded,
                  color: isSelected ? Colors.white : color,
                  size: 22,
                ),
                const SizedBox(height: 5),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    slotName,
                    style: TextStyle(
                      color: isSelected ? Colors.white : color,
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  isSelected
                      ? 'SELECTED'
                      : status == 'available'
                          ? 'FREE'
                          : status == 'maintenance'
                              ? 'SERVICE'
                              : 'BOOKED',
                  style: TextStyle(
                    color: isSelected ? Colors.white70 : color,
                    fontSize: 7,
                    letterSpacing: 0.35,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget vehicleSection(String title, String type, IconData icon) {
    final categorySlots = getSlots(type);
    final availableCount = categorySlots.where(isSlotAvailable).length;
    final price = categorySlots.isEmpty
        ? 0.0
        : (double.tryParse(
                  valueOf(categorySlots.first['price_per_hour'], '0'),
                ) ??
                0.0);

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.fromLTRB(13, 15, 13, 13),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(17),
        border: Border.all(color: const Color(0xFFE6EBF3)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080D2854),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 39,
                height: 39,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF0FF),
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(icon, color: primaryBlue, size: 22),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                        color: navyColor,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${money(price)} / hour',
                      style: const TextStyle(
                        fontSize: 11,
                        color: Color(0xFF7A879C),
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 9,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF8F1),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$availableCount / ${categorySlots.length} free',
                  style: const TextStyle(
                    color: Color(0xFF168653),
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          if (categorySlots.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 18),
              child: Text(
                'No slots in this section.',
                style: TextStyle(color: Colors.grey),
              ),
            )
          else ...[
            parkingAisle(),
            LayoutBuilder(
              builder: (context, constraints) {
                // Use fewer columns on narrow phones so every slot stays easy to tap.
                final columns = constraints.maxWidth < 370
                    ? 3
                    : constraints.maxWidth < 520
                        ? 4
                        : 5;
                return GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: categorySlots.length,
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: columns,
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 8,
                    mainAxisExtent: 94,
                  ),
                  itemBuilder: (context, index) =>
                      slotTile(categorySlots[index]),
                );
              },
            ),
          ],
        ],
      ),
    );
  }

  void continueBooking() {
    if (selectedSlot == null) {
      showMessage(context, 'Please select a parking slot.');
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => BookingFormScreen(slot: selectedSlot!),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final selectedPrice = selectedSlot == null
        ? 0.0
        : (double.tryParse(
                  valueOf(selectedSlot!['price_per_hour'], '0'),
                ) ??
                0.0);

    return Scaffold(
      backgroundColor: const Color(0xFFF3F6FB),
      appBar: AppBar(
        title: Text(valueOf(widget.location['name'], 'Select Parking')),
        actions: [
          IconButton(
            onPressed: loadSlots,
            tooltip: 'Refresh slots',
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator())
          : slots.isEmpty
              ? const Center(child: Text('No parking slots available.'))
              : ListView(
                  padding: const EdgeInsets.fromLTRB(15, 16, 15, 22),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(19),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [darkBlue, primaryBlue],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: Row(
                        children: [
                          const Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Choose Your Space',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 20,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                SizedBox(height: 6),
                                Text(
                                  'Tap an available slot to select it.',
                                  style: TextStyle(
                                    color: Colors.white70,
                                    fontSize: 12,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Container(
                            width: 48,
                            height: 48,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.local_parking_rounded,
                              color: Colors.white,
                              size: 29,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 13),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: const Color(0xFFE8EDF4)),
                      ),
                      child: Wrap(
                        spacing: 14,
                        runSpacing: 9,
                        children: [
                          legend(availableColor, 'Available'),
                          legend(selectedColor, 'Selected'),
                          legend(bookedColor, 'Booked'),
                          legend(maintenanceColor, 'Maintenance'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 17),
                    vehicleSection(
                      'Bike Parking',
                      'bike',
                      Icons.two_wheeler_rounded,
                    ),
                    vehicleSection(
                      'Scooter Parking',
                      'scooter',
                      Icons.electric_scooter_rounded,
                    ),
                    vehicleSection(
                      'Car Parking',
                      'car',
                      Icons.directions_car_rounded,
                    ),
                  ],
                ),
      bottomNavigationBar: selectedSlot == null
          ? null
          : SafeArea(
              child: Container(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  boxShadow: [
                    BoxShadow(
                      color: Color(0x160D2854),
                      blurRadius: 15,
                      offset: Offset(0, -4),
                    ),
                  ],
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'YOUR SELECTED SPACE',
                            style: TextStyle(
                              color: Color(0xFF8792A5),
                              fontSize: 9,
                              letterSpacing: 0.8,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            '${valueOf(selectedSlot!['slot_number'])}  •  ${money(selectedPrice)}/hr',
                            style: const TextStyle(
                              color: navyColor,
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                    ElevatedButton.icon(
                      onPressed: continueBooking,
                      icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                      label: const Text('Continue'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: selectedColor,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 17,
                          vertical: 14,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

// BOOKING FORM
// -----------------------------------------------------------------------------

class BookingFormScreen extends StatefulWidget {
  final Map<String, dynamic> slot;
  const BookingFormScreen({super.key, required this.slot});
  @override
  State<BookingFormScreen> createState() => _BookingFormScreenState();
}

class _BookingFormScreenState extends State<BookingFormScreen> {
  final vehicleController = TextEditingController();
  DateTime selectedDate = DateTime.now();
  TimeOfDay selectedTime = TimeOfDay.now();
  int duration = 1;
  bool loading = false;

  Future<void> chooseDate() async {
    final today = DateUtils.dateOnly(DateTime.now());
    final date = await showDatePicker(
      context: context,
      initialDate: selectedDate.isBefore(today) ? today : selectedDate,
      firstDate: today,
      lastDate: today.add(const Duration(days: 365)),
    );
    if (date != null && mounted) {
      setState(() => selectedDate = date);
    }
  }

  Future<void> chooseTime() async {
    final time = await showTimePicker(
      context: context,
      initialTime: selectedTime,
    );
    if (time != null && mounted) {
      setState(() => selectedTime = time);
    }
  }

  Future<void> bookParking() async {
    if (vehicleController.text.trim().isEmpty) {
      showMessage(context, 'Enter your vehicle number.');
      return;
    }
    final now = TimeOfDay.now();
    final selectedMinutes = selectedTime.hour * 60 + selectedTime.minute;
    final currentMinutes = now.hour * 60 + now.minute;
    if (DateUtils.isSameDay(selectedDate, DateTime.now()) &&
        selectedMinutes < currentMinutes) {
      showMessage(context, 'Please choose a future start time.');
      return;
    }
    final date = selectedDate.toIso8601String().split('T').first;
    final hour = selectedTime.hour.toString().padLeft(2, '0');
    final minute = selectedTime.minute.toString().padLeft(2, '0');
    setState(() => loading = true);
    try {
      final response = await apiRequest('/bookings/${widget.slot['id']}', method: 'POST', body: {
        'vehicle_number': vehicleController.text.trim(), 'booking_date': date,
        'start_time': '$hour:$minute', 'duration_hours': duration,
      });
      if (response.statusCode == 201 || response.statusCode == 200) {
        final data = decodeResponse(response);
        if (!mounted) return;
        Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => BookingConfirmationScreen(booking: asMap(data['booking']))));
      } else if (mounted) {
        showMessage(context, errorMessage(response));
      }
    } catch (_) {
      if (mounted) showMessage(context, 'Booking failed. Try again.');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  void dispose() {
    vehicleController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final slotNumber = valueOf(
      widget.slot['slot_number'] ?? widget.slot['slot_name'],
      'Selected slot',
    );
    final price = double.tryParse(
          valueOf(widget.slot['price_per_hour'], '0'),
        ) ??
        0.0;

    return Scaffold(
      appBar: AppBar(title: const Text('Book Parking')),
      backgroundColor: backgroundColor,
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [darkBlue, primaryBlue],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Row(
              children: [
                const Icon(Icons.local_parking_rounded,
                    color: Colors.white, size: 34),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Complete Your Booking',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.w800)),
                      const SizedBox(height: 5),
                      Text('$slotNumber  •  ${money(price)} / hour',
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 12)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          Container(
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(17),
              border: Border.all(color: const Color(0xFFE6EBF3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Vehicle Details',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: navyColor)),
                const SizedBox(height: 13),
                TextField(
                  controller: vehicleController,
                  textCapitalization: TextCapitalization.characters,
                  decoration: InputDecoration(
                    labelText: 'Vehicle Number',
                    hintText: 'e.g. BA 1 PA 1234',
                    prefixIcon: const Icon(Icons.directions_car_outlined),
                    filled: true,
                    fillColor: const Color(0xFFF7F9FC),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                ),
                const SizedBox(height: 22),
                const Text('Date & Time',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                        color: navyColor)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: chooseDate,
                        icon: const Icon(Icons.calendar_month_rounded),
                        label: Text(
                            '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}'),
                        style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14)),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: chooseTime,
                        icon: const Icon(Icons.access_time_rounded),
                        label: Text(selectedTime.format(context)),
                        style: OutlinedButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 14)),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                DropdownButtonFormField<int>(
                  initialValue: duration,
                  decoration: InputDecoration(
                    labelText: 'Parking Duration',
                    prefixIcon: const Icon(Icons.timelapse_rounded),
                    border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  items: List.generate(
                    24,
                    (index) => DropdownMenuItem(
                        value: index + 1,
                        child: Text('${index + 1} hour(s)')),
                  ),
                  onChanged: (value) {
                    if (value != null) setState(() => duration = value);
                  },
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          SizedBox(
            height: 54,
            child: ElevatedButton.icon(
              onPressed: loading ? null : bookParking,
              icon: loading
                  ? const SizedBox(
                      width: 19,
                      height: 19,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.check_circle_outline_rounded),
              label: Text(loading ? 'Processing...' : 'Confirm Booking'),
              style: ElevatedButton.styleFrom(
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(13))),
            ),
          ),
          const SizedBox(height: 10),
          const Text(
            'Your selected slot will be checked for availability before the booking is confirmed.',
            textAlign: TextAlign.center,
            style: TextStyle(color: Color(0xFF7A879C), fontSize: 11),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// BOOKING CONFIRMATION
// -----------------------------------------------------------------------------

class BookingConfirmationScreen extends StatelessWidget {
  final Map<String, dynamic> booking;
  const BookingConfirmationScreen({super.key, required this.booking});

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Booking Confirmation')),
    body: Center(child: Padding(padding: const EdgeInsets.all(25), child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Icon(Icons.check_circle, color: Colors.green, size: 85),
      const SizedBox(height: 20),
      const Text('Booking Successful!', style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold)),
      const SizedBox(height: 15),
      Text(valueOf(booking['booking_code']), style: const TextStyle(color: primaryBlue, fontWeight: FontWeight.bold, fontSize: 18)),
      const SizedBox(height: 20),
      Text('Amount: ${money(booking['total_amount'])}'),
      const SizedBox(height: 30),
      ElevatedButton(
        onPressed: () => Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const MyBookingsScreen())),
        child: const Text('View My Bookings'),
      ),
    ]))),
  );
}

// -----------------------------------------------------------------------------
// MY BOOKINGS
// -----------------------------------------------------------------------------

class MyBookingsScreen extends StatefulWidget {
  const MyBookingsScreen({super.key});
  @override
  State<MyBookingsScreen> createState() => _MyBookingsScreenState();
}

class _MyBookingsScreenState extends State<MyBookingsScreen> {
  List<dynamic> bookings = [];
  bool loading = true;

  @override
  void initState() { super.initState(); loadBookings(); }

  Future<void> loadBookings() async {
    if (mounted) setState(() => loading = true);
    try {
      final response = await apiRequest('/my-bookings');
      if (response.statusCode == 200) {
        final data = decodeResponse(response);
        if (mounted) setState(() => bookings = asList(data['bookings']));
      } else if (mounted) {
        showMessage(context, errorMessage(response));
      }
    } catch (_) {
      if (mounted) showMessage(context, 'Could not load your bookings.');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> cancelBooking(Map<String, dynamic> booking) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel Booking?'),
        content: const Text('Are you sure you want to cancel this booking?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('No')),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Yes, Cancel')),
        ],
      ),
    );
    if (confirm != true) return;
    try {
      final response = await apiRequest('/bookings/${booking['id']}/cancel', method: 'POST');
      if (response.statusCode == 200) {
        if (mounted) showMessage(context, 'Booking cancelled.');
        loadBookings();
      } else if (mounted) {
        showMessage(context, errorMessage(response));
      }
    } catch (_) {
      if (mounted) showMessage(context, 'Could not cancel booking.');
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('My Bookings'), actions: [IconButton(onPressed: loadBookings, icon: const Icon(Icons.refresh))]),
    body: loading ? const Center(child: CircularProgressIndicator())
      : bookings.isEmpty ? const Center(child: Text('You have no bookings yet.'))
      : ListView.builder(
        padding: const EdgeInsets.all(15), itemCount: bookings.length,
        itemBuilder: (context, index) {
          final booking = asMap(bookings[index]);
          final slot = asMap(booking['parking_slot']);
          final location = asMap(slot['parking_location']);
          final payment = asMap(booking['payment']);
          final status = valueOf(booking['status'], 'pending');
          final paid = valueOf(payment['status']).toLowerCase() == 'paid' || valueOf(payment['status']).toLowerCase() == 'successful';
          final cancelled = status.toLowerCase() == 'cancelled';
          return Card(
            color: Colors.white, margin: const EdgeInsets.only(bottom: 15),
            child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(valueOf(location['name'], 'Parking Location'), style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
              const Divider(),
              Text('Booking Code: ${valueOf(booking['booking_code'], '-')}'),
              Text('Slot: ${valueOf(slot['slot_number'] ?? slot['slot_name'], '-')}'),
              Text('Vehicle: ${valueOf(booking['vehicle_number'], '-')}'),
              Text('Date: ${formatBookingDate(booking['booking_date'])}'),
              Text('Start Time: ${formatBookingTime(booking['start_time'])}'),
              Text('End Time: ${formatBookingTime(booking['end_time'])}'),
              Text('Duration: ${valueOf(booking['duration_hours'] ?? booking['duration'], '-')} hour(s)'),
              Text('Amount: ${money(booking['total_amount'])}'),
              Text('Status: ${status.toUpperCase()}'),
              const SizedBox(height: 12),
              if (!paid && !cancelled) SizedBox(width: double.infinity, child: ElevatedButton(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => PaymentScreen(booking: booking))).then((_) => loadBookings()),
                child: const Text('Make Payment'),
              )),
              if (paid && !cancelled) SizedBox(width: double.infinity, child: ElevatedButton.icon(
                onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => QRPassScreen(booking: booking))),
                icon: const Icon(Icons.qr_code), label: const Text('View QR Pass'),
              )),
              if (!cancelled && (status.toLowerCase() == 'pending' || status.toLowerCase() == 'confirmed'))
                OutlinedButton(onPressed: () => cancelBooking(booking), child: const Text('Cancel Booking')),
            ])),
          );
        },
      ),
  );
}

// -----------------------------------------------------------------------------
// PAYMENT
// -----------------------------------------------------------------------------

class PaymentScreen extends StatefulWidget {
  final Map<String, dynamic> booking;
  const PaymentScreen({super.key, required this.booking});
  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  String selectedMethod = 'esewa';
  bool loading = false;

  Future<void> makePayment() async {
    setState(() => loading = true);
    try {
      final response = await apiRequest('/bookings/${widget.booking['id']}/payment', method: 'POST', body: {'payment_method': selectedMethod});
      if (response.statusCode == 200 || response.statusCode == 201) {
        if (!mounted) return;
        showMessage(context, 'Payment successful!');
        Navigator.pop(context);
      } else if (mounted) {
        showMessage(context, errorMessage(response));
      }
    } catch (_) {
      if (mounted) showMessage(context, 'Payment failed.');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Widget paymentOption(String value, String label, IconData icon) {
    final isSelected = selectedMethod == value;
    return InkWell(
      onTap: () => setState(() => selectedMethod = value),
      borderRadius: BorderRadius.circular(14),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: isSelected ? const Color(0xFFEAF1FF) : Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isSelected ? primaryBlue : const Color(0xFFE5EAF2),
            width: isSelected ? 1.7 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: isSelected ? Colors.white : const Color(0xFFF1F5FB),
                borderRadius: BorderRadius.circular(11),
              ),
              child: Icon(icon, color: primaryBlue),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(label,
                  style: const TextStyle(
                      fontWeight: FontWeight.w700, color: navyColor)),
            ),
            Icon(
              isSelected
                  ? Icons.radio_button_checked_rounded
                  : Icons.radio_button_off_rounded,
              color: isSelected ? primaryBlue : const Color(0xFF9AA6B8),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Payment')),
        backgroundColor: backgroundColor,
        body: ListView(
          padding: const EdgeInsets.all(18),
          children: [
            const Text('Complete Your Payment',
                style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w800,
                    color: navyColor)),
            const SizedBox(height: 6),
            const Text('Choose your preferred payment method.',
                style: TextStyle(color: Color(0xFF7A879C))),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(19),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                    colors: [darkBlue, primaryBlue],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight),
                borderRadius: BorderRadius.circular(17),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('TOTAL AMOUNT',
                      style: TextStyle(
                          color: Colors.white70,
                          fontSize: 11,
                          letterSpacing: 1.1,
                          fontWeight: FontWeight.w700)),
                  const SizedBox(height: 7),
                  Text(money(widget.booking['total_amount']),
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 30,
                          fontWeight: FontWeight.w800)),
                  const SizedBox(height: 8),
                  Text(
                      'Booking ${valueOf(widget.booking['booking_code'], '-')} ',
                      style: const TextStyle(
                          color: Colors.white70, fontSize: 12)),
                ],
              ),
            ),
            const SizedBox(height: 22),
            const Text('Payment Method',
                style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 16,
                    color: navyColor)),
            const SizedBox(height: 12),
            paymentOption('esewa', 'eSewa', Icons.account_balance_wallet_rounded),
            paymentOption('khalti', 'Khalti', Icons.wallet_rounded),
            paymentOption('card', 'Debit / Credit Card', Icons.credit_card_rounded),
            paymentOption('cash', 'Cash at Parking Counter', Icons.payments_rounded),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFFFFF8E8),
                borderRadius: BorderRadius.circular(11),
              ),
              child: const Row(
                children: [
                  Icon(Icons.info_outline_rounded,
                      color: Color(0xFFAD7815), size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Demo payment only. No real money is charged.',
                      style: TextStyle(
                          color: Color(0xFF8A681F), fontSize: 11),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            SizedBox(
              height: 53,
              child: ElevatedButton.icon(
                onPressed: loading ? null : makePayment,
                icon: loading
                    ? const SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Icon(Icons.lock_outline_rounded),
                label: Text(loading ? 'Processing...' : 'Confirm Payment'),
                style: ElevatedButton.styleFrom(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(13))),
              ),
            ),
          ],
        ),
      );
}

// -----------------------------------------------------------------------------
// QR PARKING PASS
// -----------------------------------------------------------------------------

class QRPassScreen extends StatelessWidget {
  final Map<String, dynamic> booking;
  const QRPassScreen({super.key, required this.booking});

  Widget _passDetail(String label, String value) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: 92,
              child: Text(label,
                  style: const TextStyle(
                      color: Color(0xFF7A879C), fontSize: 12)),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(value,
                  textAlign: TextAlign.end,
                  style: const TextStyle(
                      color: navyColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final slot = asMap(booking['parking_slot']);
    final location = asMap(slot['parking_location']);
    final qrData = jsonEncode({
      'booking_id': booking['id'],
      'booking_code': booking['booking_code'],
      'vehicle_number': booking['vehicle_number'],
    });
    return Scaffold(
      appBar: AppBar(title: const Text('Digital Parking Pass')),
      backgroundColor: backgroundColor,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(18),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(22),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: const Color(0xFFE4EAF3)),
              boxShadow: const [
                BoxShadow(
                    color: Color(0x100D2854),
                    blurRadius: 18,
                    offset: Offset(0, 7)),
              ],
            ),
            child: Column(
              children: [
                Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                      color: const Color(0xFFEAF1FF),
                      borderRadius: BorderRadius.circular(17)),
                  child: const Icon(Icons.local_parking_rounded,
                      color: primaryBlue, size: 34),
                ),
                const SizedBox(height: 12),
                const Text('DIGITAL PARKING PASS',
                    style: TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                        color: navyColor,
                        letterSpacing: 0.5)),
                const SizedBox(height: 5),
                const Text('Present this pass at the parking entrance',
                    textAlign: TextAlign.center,
                    style: TextStyle(color: Color(0xFF7A879C), fontSize: 11)),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: const Color(0xFFE6EBF3))),
                  child: QrImageView(
                      data: qrData,
                      version: QrVersions.auto,
                      size: 215,
                      backgroundColor: Colors.white),
                ),
                const SizedBox(height: 16),
                Text(valueOf(booking['booking_code']),
                    style: const TextStyle(
                        color: primaryBlue,
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.5)),
                const Divider(height: 30),
                _passDetail('Location', valueOf(location['name'], '-')),
                _passDetail('Vehicle', valueOf(booking['vehicle_number'], '-')),
                _passDetail('Date', formatBookingDate(booking['booking_date'])),
                _passDetail('Start time', formatBookingTime(booking['start_time'])),
                _passDetail('Amount', money(booking['total_amount'])),
                const SizedBox(height: 18),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                      color: const Color(0xFFEAF8F1),
                      borderRadius: BorderRadius.circular(12)),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.verified_rounded,
                          color: Color(0xFF168653), size: 18),
                      SizedBox(width: 7),
                      Text('Keep this QR pass ready for entry',
                          style: TextStyle(
                              color: Color(0xFF168653),
                              fontWeight: FontWeight.w700,
                              fontSize: 11)),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// PROFILE
// -----------------------------------------------------------------------------


class ProfileScreen extends StatefulWidget {
  final VoidCallback onLogout;

  const ProfileScreen({super.key, required this.onLogout});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final TextEditingController nameController;
  late final TextEditingController emailController;

  final formKey = GlobalKey<FormState>();
  final passwordFormKey = GlobalKey<FormState>();

  final currentPasswordController = TextEditingController();
  final newPasswordController = TextEditingController();
  final confirmPasswordController = TextEditingController();

  bool editing = false;
  bool saving = false;
  bool changingPassword = false;
  bool showPasswordForm = false;

  bool hideCurrentPassword = true;
  bool hideNewPassword = true;
  bool hideConfirmPassword = true;

  @override
  void initState() {
    super.initState();

    nameController = TextEditingController(
      text: valueOf(loggedInUser?['name'], 'Customer'),
    );

    emailController = TextEditingController(
      text: valueOf(loggedInUser?['email']),
    );
  }

  Future<void> saveProfile() async {
    if (!formKey.currentState!.validate()) return;

    final name = nameController.text.trim();
    final email = emailController.text.trim();

    setState(() => saving = true);

    try {
      final response = await apiRequest(
        '/profile',
        method: 'PUT',
        body: {
          'name': name,
          'email': email,
        },
      );

      final data = decodeResponse(response);

      if (response.statusCode == 200) {
        final updatedData = data['user'] ?? data['data'];

        if (updatedData is Map) {
          loggedInUser = {
            ...?loggedInUser,
            ...asMap(updatedData),
          };
        }

        loggedInUser = {
          ...?loggedInUser,
          'name': name,
          'email': email,
        };

        if (!mounted) return;

        setState(() {
          editing = false;
        });

        showMessage(
          context,
          valueOf(data['message'], 'Profile updated successfully.'),
        );
      } else {
        if (mounted) {
          showMessage(context, errorMessage(response));
        }
      }
    } catch (_) {
      if (mounted) {
        showMessage(
          context,
          'Connection error. Please check the Laravel server.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => saving = false);
      }
    }
  }

  void cancelEditing() {
    nameController.text = valueOf(loggedInUser?['name'], 'Customer');
    emailController.text = valueOf(loggedInUser?['email']);

    setState(() {
      editing = false;
    });
  }

  Future<void> changePassword() async {
    if (!passwordFormKey.currentState!.validate()) return;

    final currentPassword = currentPasswordController.text;
    final newPassword = newPasswordController.text;
    final confirmPassword = confirmPasswordController.text;

    setState(() => changingPassword = true);

    try {
      final response = await apiRequest(
        '/change-password',
        method: 'PUT',
        body: {
          'current_password': currentPassword,
          'new_password': newPassword,
          'new_password_confirmation': confirmPassword,
        },
      );

      final data = decodeResponse(response);

      if (response.statusCode == 200) {
        currentPasswordController.clear();
        newPasswordController.clear();
        confirmPasswordController.clear();

        if (!mounted) return;

        setState(() {
          showPasswordForm = false;
        });

        showMessage(
          context,
          valueOf(data['message'], 'Password changed successfully.'),
        );
      } else {
        if (mounted) {
          showMessage(context, errorMessage(response));
        }
      }
    } catch (_) {
      if (mounted) {
        showMessage(
          context,
          'Connection error. Please check the Laravel server.',
        );
      }
    } finally {
      if (mounted) {
        setState(() => changingPassword = false);
      }
    }
  }

  void cancelPasswordChange() {
    currentPasswordController.clear();
    newPasswordController.clear();
    confirmPasswordController.clear();

    setState(() {
      showPasswordForm = false;
    });
  }

  @override
  void dispose() {
    nameController.dispose();
    emailController.dispose();
    currentPasswordController.dispose();
    newPasswordController.dispose();
    confirmPasswordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final name = valueOf(loggedInUser?['name'], 'Customer');
    final email = valueOf(loggedInUser?['email'], 'Not available');
    final role = valueOf(loggedInUser?['role'], 'customer');

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(22),
        children: [
          const SizedBox(height: 20),

          Center(
            child: CircleAvatar(
              radius: 48,
              backgroundColor: const Color(0xFFE5ECFF),
              child: Text(
                name.isNotEmpty ? name[0].toUpperCase() : 'C',
                style: const TextStyle(
                  fontSize: 38,
                  color: primaryBlue,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),

          const SizedBox(height: 15),

          Center(
            child: Text(
              name,
              style: const TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),

          const Center(
            child: Text(
              'Parking Account',
              style: TextStyle(color: Colors.grey),
            ),
          ),

          const SizedBox(height: 35),

          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Personal Information',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),

              if (!editing)
                TextButton.icon(
                  onPressed: () {
                    setState(() => editing = true);
                  },
                  icon: const Icon(Icons.edit_outlined),
                  label: const Text('Edit'),
                ),
            ],
          ),

          const SizedBox(height: 15),

          if (editing)
            Form(
              key: formKey,
              child: Column(
                children: [
                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: 'Full Name',
                      prefixIcon: Icon(Icons.person_outline),
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter your full name.';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 16),

                  TextFormField(
                    controller: emailController,
                    keyboardType: TextInputType.emailAddress,
                    decoration: const InputDecoration(
                      labelText: 'Email Address',
                      prefixIcon: Icon(Icons.email_outlined),
                      border: OutlineInputBorder(),
                    ),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Please enter your email address.';
                      }
                      if (!isValidEmail(value)) {
                        return 'Please enter a valid email address.';
                      }
                      return null;
                    },
                  ),

                  const SizedBox(height: 20),

                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: saving ? null : cancelEditing,
                          child: const Text('Cancel'),
                        ),
                      ),

                      const SizedBox(width: 12),

                      Expanded(
                        child: ElevatedButton.icon(
                          onPressed: saving ? null : saveProfile,
                          icon: saving
                              ? const SizedBox(
                                  width: 17,
                                  height: 17,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: Colors.white,
                                  ),
                                )
                              : const Icon(Icons.save_outlined),
                          label: Text(
                            saving ? 'Saving...' : 'Save Changes',
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: primaryBlue,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 13),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            )
          else ...[
            Card(
              color: Colors.white,
              child: ListTile(
                leading: const Icon(Icons.person, color: primaryBlue),
                title: const Text('Full Name'),
                subtitle: Text(name),
              ),
            ),

            Card(
              color: Colors.white,
              child: ListTile(
                leading: const Icon(Icons.email, color: primaryBlue),
                title: const Text('Email Address'),
                subtitle: Text(email),
              ),
            ),
          ],

          const SizedBox(height: 10),

          Card(
            color: Colors.white,
            child: ListTile(
              leading: const Icon(Icons.badge, color: primaryBlue),
              title: const Text('Account Role'),
              subtitle: Text(role.toUpperCase()),
            ),
          ),

          const SizedBox(height: 22),

          const Text(
            'Security',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),

          const SizedBox(height: 12),

          Card(
            color: Colors.white,
            child: ListTile(
              leading: Container(
                padding: const EdgeInsets.all(9),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF0FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.lock_outline,
                  color: primaryBlue,
                ),
              ),
              title: const Text(
                'Change Password',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              subtitle: const Text('Update your account password'),
              trailing: Icon(
                showPasswordForm
                    ? Icons.keyboard_arrow_up
                    : Icons.arrow_forward_ios,
                size: 17,
                color: primaryBlue,
              ),
              onTap: () {
                setState(() {
                  showPasswordForm = !showPasswordForm;
                });
              },
            ),
          ),

          if (showPasswordForm) ...[
            const SizedBox(height: 14),

            Card(
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Form(
                  key: passwordFormKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Update Password',
                        style: TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),

                      const SizedBox(height: 7),

                      const Text(
                        'Enter your current password and choose a new password.',
                        style: TextStyle(
                          color: Colors.grey,
                          fontSize: 12,
                        ),
                      ),

                      const SizedBox(height: 20),

                      TextFormField(
                        controller: currentPasswordController,
                        obscureText: hideCurrentPassword,
                        decoration: InputDecoration(
                          labelText: 'Current Password',
                          prefixIcon: const Icon(Icons.lock_outline),
                          suffixIcon: IconButton(
                            onPressed: () {
                              setState(() {
                                hideCurrentPassword = !hideCurrentPassword;
                              });
                            },
                            icon: Icon(
                              hideCurrentPassword
                                  ? Icons.visibility
                                  : Icons.visibility_off,
                            ),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter your current password.';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 16),

                      TextFormField(
                        controller: newPasswordController,
                        obscureText: hideNewPassword,
                        decoration: InputDecoration(
                          labelText: 'New Password',
                          prefixIcon: const Icon(Icons.lock_reset),
                          suffixIcon: IconButton(
                            onPressed: () {
                              setState(() {
                                hideNewPassword = !hideNewPassword;
                              });
                            },
                            icon: Icon(
                              hideNewPassword
                                  ? Icons.visibility
                                  : Icons.visibility_off,
                            ),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please enter a new password.';
                          }
                          return passwordValidationMessage(value);
                        },
                      ),

                      const SizedBox(height: 16),

                      TextFormField(
                        controller: confirmPasswordController,
                        obscureText: hideConfirmPassword,
                        decoration: InputDecoration(
                          labelText: 'Confirm New Password',
                          prefixIcon: const Icon(Icons.verified_user_outlined),
                          suffixIcon: IconButton(
                            onPressed: () {
                              setState(() {
                                hideConfirmPassword = !hideConfirmPassword;
                              });
                            },
                            icon: Icon(
                              hideConfirmPassword
                                  ? Icons.visibility
                                  : Icons.visibility_off,
                            ),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Please confirm your new password.';
                          }
                          if (value != newPasswordController.text) {
                            return 'Passwords do not match.';
                          }
                          return null;
                        },
                      ),

                      const SizedBox(height: 10),

                      const Text(
                        'Password must contain at least 8 characters, uppercase and lowercase letters, a number, and a symbol.',
                        style: TextStyle(
                          color: Color(0xFF718096),
                          fontSize: 11,
                          height: 1.5,
                        ),
                      ),

                      const SizedBox(height: 20),

                      Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: changingPassword
                                  ? null
                                  : cancelPasswordChange,
                              child: const Text('Cancel'),
                            ),
                          ),

                          const SizedBox(width: 12),

                          Expanded(
                            child: ElevatedButton(
                              onPressed:
                                  changingPassword ? null : changePassword,
                              child: changingPassword
                                  ? const SizedBox(
                                      height: 20,
                                      width: 20,
                                      child: CircularProgressIndicator(
                                        color: Colors.white,
                                        strokeWidth: 2,
                                      ),
                                    )
                                  : const Text('Update Password'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],

          const SizedBox(height: 30),

          SizedBox(
            height: 52,
            child: ElevatedButton.icon(
              onPressed: () {
                showDialog(
                  context: context,
                  builder: (dialogContext) => AlertDialog(
                    title: const Text('Logout'),
                    content: const Text(
                      'Are you sure you want to logout?',
                    ),
                    actions: [
                      TextButton(
                        onPressed: () {
                          Navigator.pop(dialogContext);
                        },
                        child: const Text('Cancel'),
                      ),

                      ElevatedButton(
                        onPressed: () {
                          Navigator.pop(dialogContext);
                          widget.onLogout();
                        },
                        child: const Text('Logout'),
                      ),
                    ],
                  ),
                );
              },
              icon: const Icon(Icons.logout),
              label: const Text('Logout'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red,
                foregroundColor: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// OPERATOR DASHBOARD - modern UI, connected to the tested Laravel API endpoints
// -----------------------------------------------------------------------------

// -----------------------------------------------------------------------------
// OPERATOR PARKING SLOT MANAGEMENT
// -----------------------------------------------------------------------------

class OperatorParkingSlotsScreen extends StatefulWidget {
  final Map<String, dynamic> location;

  const OperatorParkingSlotsScreen({
    super.key,
    required this.location,
  });

  @override
  State<OperatorParkingSlotsScreen> createState() =>
      _OperatorParkingSlotsScreenState();
}

class _OperatorParkingSlotsScreenState
    extends State<OperatorParkingSlotsScreen> {
  List<dynamic> slots = [];
  bool loading = true;
  bool saving = false;
  String selectedVehicle = 'all';
  String searchText = '';

  static const Color navy = Color(0xFF263449);
  static const Color blue = Color(0xFF2563EB);
  static const Color paleBlue = Color(0xFFEFF6FF);
  @override
  void initState() {
    super.initState();
    loadSlots();
  }

  Future<void> loadSlots() async {
    if (mounted) setState(() => loading = true);

    try {
      final response = await apiRequest(
        '/parking-locations/${widget.location['id']}/slots',
      );

      if (response.statusCode == 200) {
        final data = decodeResponse(response);
        if (mounted) {
          setState(() => slots = asList(data['slots']));
        }
      } else if (mounted) {
        showMessage(context, errorMessage(response));
      }
    } catch (_) {
      if (mounted) {
        showMessage(context, 'Could not load parking slots.');
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> showSlotForm({Map<String, dynamic>? slot}) async {
    final number = TextEditingController(
      text: valueOf(slot?['slot_number']),
    );
    final price = TextEditingController(
      text: valueOf(slot?['price_per_hour']),
    );

    String vehicleType =
        valueOf(slot?['vehicle_type'], 'car').toLowerCase();
    String status =
        valueOf(slot?['status'], 'available').toLowerCase();
    final formKey = GlobalKey<FormState>();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, refreshDialog) => AlertDialog(
          backgroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
          ),
          title: Text(
            slot == null ? 'Add Parking Slot' : 'Update Parking Slot',
            style: const TextStyle(
              color: navy,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: SingleChildScrollView(
            child: Form(
              key: formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: number,
                    decoration: const InputDecoration(
                      labelText: 'Slot number',
                      hintText: 'e.g. A01',
                    ),
                    validator: (v) =>
                        v == null || v.trim().isEmpty
                            ? 'Enter slot number'
                            : null,
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: vehicleType,
                    decoration: const InputDecoration(
                      labelText: 'Vehicle type',
                    ),
                    items: const [
                      DropdownMenuItem(value: 'car', child: Text('Car')),
                      DropdownMenuItem(value: 'bike', child: Text('Bike')),
                      DropdownMenuItem(
                        value: 'scooter',
                        child: Text('Scooter'),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        refreshDialog(() => vehicleType = v);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: price,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Price per hour (Rs.)',
                    ),
                    validator: (v) {
                      final amount = double.tryParse((v ?? '').trim());
                      return amount == null || amount <= 0
                          ? 'Enter a price greater than zero'
                          : null;
                    },
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: status,
                    decoration: const InputDecoration(
                      labelText: 'Slot status',
                    ),
                    items: const [
                      DropdownMenuItem(
                        value: 'available',
                        child: Text('Available'),
                      ),
                      DropdownMenuItem(
                        value: 'occupied',
                        child: Text('Occupied'),
                      ),
                      DropdownMenuItem(
                        value: 'reserved',
                        child: Text('Reserved'),
                      ),
                      DropdownMenuItem(
                        value: 'maintenance',
                        child: Text('Maintenance'),
                      ),
                    ],
                    onChanged: (v) {
                      if (v != null) {
                        refreshDialog(() => status = v);
                      }
                    },
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: saving ? null : () => Navigator.pop(dialogContext),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: saving
                  ? null
                  : () async {
                      if (!formKey.currentState!.validate()) return;

                      refreshDialog(() => saving = true);
                      final body = <String, dynamic>{
                        'slot_number': number.text.trim(),
                        'vehicle_type': vehicleType,
                        'price_per_hour': double.parse(price.text.trim()),
                        'status': status,
                      };

                      try {
                        final response = slot == null
                            ? await apiRequest(
                                '/parking-locations/${widget.location['id']}/slots',
                                method: 'POST',
                                body: body,
                              )
                            : await apiRequest(
                                '/parking-slots/${slot['id']}',
                                method: 'PUT',
                                body: body,
                              );

                        if (response.statusCode == 200 ||
                            response.statusCode == 201) {
                          if (dialogContext.mounted) {
                            Navigator.pop(dialogContext);
                          }
                          if (mounted) {
                            showMessage(
                              context,
                              valueOf(
                                decodeResponse(response)['message'],
                                'Slot saved successfully.',
                              ),
                            );
                          }
                          await loadSlots();
                        } else if (dialogContext.mounted) {
                          showMessage(dialogContext, errorMessage(response));
                        }
                      } catch (_) {
                        if (dialogContext.mounted) {
                          showMessage(
                            dialogContext,
                            'Could not save slot. Check your connection.',
                          );
                        }
                      } finally {
                        saving = false;
                        if (mounted) setState(() {});
                      }
                    },
              child: saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('Save'),
            ),
          ],
        ),
      ),
    );

    number.dispose();
    price.dispose();
  }

  Color statusColor(String status) {
    switch (status.toLowerCase()) {
      case 'available':
        return const Color(0xFF168653);
      case 'maintenance':
        return const Color(0xFF64748B);
      case 'occupied':
        return const Color(0xFFB54747);
      default:
        return const Color(0xFFB7791F);
    }
  }

  IconData vehicleIcon(String type) {
    switch (type.toLowerCase()) {
      case 'car':
        return Icons.directions_car_rounded;
      case 'scooter':
        return Icons.electric_scooter_rounded;
      default:
        return Icons.two_wheeler_rounded;
    }
  }

  int countStatus(String status) => slots
      .where((raw) => valueOf(asMap(raw)['status']).toLowerCase() == status)
      .length;

  Widget summaryCard(String title, int count, Color color, IconData icon) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFFE7EDF6)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 19),
            const SizedBox(height: 8),
            Text(
              '$count',
              style: const TextStyle(
                color: navy,
                fontSize: 21,
                fontWeight: FontWeight.w900,
              ),
            ),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Color(0xFF75839A),
                fontSize: 10,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget filterChip(String value, String label) {
    final selected = selectedVehicle == value;
    return ChoiceChip(
      label: Text(label),
      selected: selected,
      onSelected: (_) => setState(() => selectedVehicle = value),
      selectedColor: blue,
      backgroundColor: Colors.white,
      side: BorderSide(
        color: selected ? blue : const Color(0xFFE1E8F2),
      ),
      labelStyle: TextStyle(
        color: selected ? Colors.white : const Color(0xFF52627A),
        fontWeight: FontWeight.w700,
        fontSize: 12,
      ),
      showCheckmark: false,
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 5),
    );
  }

  Widget slotCard(Map<String, dynamic> slot) {
    final status = valueOf(slot['status'], 'available').toLowerCase();
    final type = valueOf(slot['vehicle_type'], 'vehicle').toLowerCase();
    final color = statusColor(status);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE7EDF6)),
        boxShadow: const [
          BoxShadow(
            color: Color(0x080F2B50),
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: paleBlue,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Icon(vehicleIcon(type), color: blue, size: 25),
          ),
          const SizedBox(width: 13),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  valueOf(slot['slot_number'], 'Parking Slot'),
                  style: const TextStyle(
                    color: navy,
                    fontWeight: FontWeight.w900,
                    fontSize: 16,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '${type.toUpperCase()}  •  ${money(slot['price_per_hour'])}/hour',
                  style: const TextStyle(
                    color: Color(0xFF75839A),
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 9,
                    vertical: 5,
                  ),
                  decoration: BoxDecoration(
                    color: color.withOpacity(.10),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    status.toUpperCase(),
                    style: TextStyle(
                      color: color,
                      fontSize: 9,
                      fontWeight: FontWeight.w900,
                      letterSpacing: .5,
                    ),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Edit slot',
            onPressed: () => showSlotForm(slot: slot),
            icon: const Icon(Icons.edit_rounded, color: blue),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final locationName =
        valueOf(widget.location['name'], 'Parking Location');
    final address =
        valueOf(widget.location['address'], 'Minbhawan, Kathmandu');
    final filteredSlots = slots.where((raw) {
      final slot = asMap(raw);
      final type = valueOf(slot['vehicle_type']).toLowerCase();
      final number = valueOf(slot['slot_number']).toLowerCase();
      final matchesVehicle =
          selectedVehicle == 'all' || type == selectedVehicle;
      final matchesSearch = number.contains(searchText.toLowerCase());
      return matchesVehicle && matchesSearch;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF5F8FC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: navy,
        elevation: 0,
        title: const Text(
          'MANAGE PARKING SLOTS',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w900,
            letterSpacing: .8,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh',
            onPressed: loadSlots,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => showSlotForm(),
        backgroundColor: blue,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add_rounded),
        label: const Text(
          'Add Slot',
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: loading
          ? const Center(child: CircularProgressIndicator(color: blue))
          : RefreshIndicator(
              onRefresh: loadSlots,
              color: blue,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 100),
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(23),
                    child: SizedBox(
                      height: 190,
                      width: double.infinity,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.network(
                            parkingPhotoForLocation(widget.location),
                            fit: BoxFit.cover,
                            cacheWidth: photoCacheWidth(context, 190),
                            errorBuilder: (_, __, ___) => Container(
                              color: const Color(0xFFDCE8F8),
                              child: const Icon(
                                Icons.account_balance_rounded,
                                size: 76,
                                color: blue,
                              ),
                            ),
                          ),
                          Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  Color(0xDD102A56),
                                ],
                              ),
                            ),
                          ),
                          Positioned(
                            left: 17,
                            right: 17,
                            bottom: 17,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 10,
                                    vertical: 5,
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(.94),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: const Text(
                                    'OPERATOR • PARKING MANAGEMENT',
                                    style: TextStyle(
                                      color: blue,
                                      fontSize: 9,
                                      fontWeight: FontWeight.w900,
                                      letterSpacing: .6,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 9),
                                Text(
                                  locationName,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 21,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 3),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.location_on_rounded,
                                      color: Colors.white70,
                                      size: 14,
                                    ),
                                    const SizedBox(width: 4),
                                    Expanded(
                                      child: Text(
                                        address,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Parking Overview',
                    style: TextStyle(
                      color: navy,
                      fontSize: 19,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 11),
                  Row(
                    children: [
                      summaryCard(
                        'Total Slots',
                        slots.length,
                        blue,
                        Icons.local_parking_rounded,
                      ),
                      const SizedBox(width: 9),
                      summaryCard(
                        'Available',
                        countStatus('available'),
                        const Color(0xFF168653),
                        Icons.check_circle_rounded,
                      ),
                      const SizedBox(width: 9),
                      summaryCard(
                        'Occupied',
                        countStatus('occupied') + countStatus('reserved'),
                        const Color(0xFFB7791F),
                        Icons.directions_car_filled_rounded,
                      ),
                    ],
                  ),
                  const SizedBox(height: 23),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Your Parking Slots',
                          style: TextStyle(
                            color: navy,
                            fontSize: 19,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      Text(
                        '${filteredSlots.length} shown',
                        style: const TextStyle(
                          color: Color(0xFF8491A5),
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 11),
                  TextField(
                    onChanged: (value) => setState(() => searchText = value),
                    decoration: InputDecoration(
                      hintText: 'Search slot number (e.g. A01)',
                      prefixIcon: const Icon(
                        Icons.search_rounded,
                        color: blue,
                      ),
                      filled: true,
                      fillColor: Colors.white,
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 15,
                        vertical: 13,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide:
                            const BorderSide(color: Color(0xFFE7EDF6)),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(15),
                        borderSide:
                            const BorderSide(color: Color(0xFFE7EDF6)),
                      ),
                    ),
                  ),
                  const SizedBox(height: 11),
                  Wrap(
                    spacing: 7,
                    runSpacing: 4,
                    children: [
                      filterChip('all', 'All'),
                      filterChip('bike', 'Bike'),
                      filterChip('scooter', 'Scooter'),
                      filterChip('car', 'Car'),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (slots.isEmpty)
                    Container(
                      padding: const EdgeInsets.all(25),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFE7EDF6)),
                      ),
                      child: const Column(
                        children: [
                          Icon(
                            Icons.local_parking_rounded,
                            color: blue,
                            size: 42,
                          ),
                          SizedBox(height: 10),
                          Text(
                            'No parking slots yet',
                            style: TextStyle(
                              color: navy,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          SizedBox(height: 5),
                          Text(
                            'Tap Add Slot to create the first parking space.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              color: Color(0xFF75839A),
                              fontSize: 12,
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (filteredSlots.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(25),
                      child: Center(
                        child: Text(
                          'No slots match your search.',
                          style: TextStyle(color: Color(0xFF75839A)),
                        ),
                      ),
                    )
                  else
                    ...filteredSlots.map((raw) => slotCard(asMap(raw))),
                ],
              ),
            ),
    );
  }
}

// Shared revenue summary cards for Operator and Super Admin.
Widget revenueSummaryCards({
  required dynamic today,
  required dynamic month,
  required dynamic total,
}) {
  Widget card(String title, dynamic amount, IconData icon, Color accent) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE5ECF6)),
        boxShadow: const [
          BoxShadow(color: Color(0x080D2854), blurRadius: 12, offset: Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: accent.withOpacity(.11),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: accent, size: 20),
          ),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              money(amount),
              maxLines: 1,
              style: const TextStyle(
                color: Color(0xFF142B5F),
                fontSize: 19,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(height: 5),
          Text(
            title,
            style: const TextStyle(
              color: Color(0xFF7B879D),
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  return LayoutBuilder(
    builder: (context, constraints) {
      final columns = constraints.maxWidth < 390 ? 1 : 3;
      return GridView.count(
        crossAxisCount: columns,
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
        childAspectRatio: columns == 1 ? 3.0 : 1.12,
        children: [
          card("Today's Revenue", today, Icons.today_rounded, const Color(0xFF0D9C87)),
          card('This Month', month, Icons.calendar_month_rounded, const Color(0xFF356AE6)),
          card('Total Revenue', total, Icons.account_balance_wallet_rounded, const Color(0xFFE29A28)),
        ],
      );
    },
  );
}

class OperatorDashboard extends StatefulWidget {
  const OperatorDashboard({super.key});

  @override
  State<OperatorDashboard> createState() => _OperatorDashboardState();
}

class _OperatorDashboardState extends State<OperatorDashboard> {
  Map<String, dynamic> dashboard = {};
  List<dynamic> locations = [];
  final PagedList bookings = PagedList('/operator/bookings', 'bookings');
  final PagedList payments = PagedList('/operator/revenue', 'payments');

  bool loading = true;
  String selectedTab = 'Overview';

  static const Color navy = Color(0xFF142B5F);
  static const Color blue = Color(0xFF356AE6);
  static const Color page = Color(0xFFF3F6FC);
  static const Color muted = Color(0xFF7B879D);

  @override
  void initState() {
    super.initState();
    loadOperatorData();
  }

  Future<void> loadOperatorData() async {
    if (mounted) setState(() => loading = true);

    try {
      final results = await Future.wait([
        apiRequest('/operator/dashboard'),
        apiRequest('/operator/locations'),
        apiRequest(pagedEndpoint('/operator/bookings')),
        apiRequest(pagedEndpoint('/operator/revenue')),
      ]);

      if (results.every((r) => r.statusCode == 200)) {
        final dashData = decodeResponse(results[0]);
        final locationData = decodeResponse(results[1]);
        final bookingData = decodeResponse(results[2]);
        final revenueData = decodeResponse(results[3]);

        if (mounted) {
          setState(() {
            dashboard = asMap(dashData['dashboard']);
            locations = asList(locationData['locations']);
            bookings.reset(bookingData);
            payments.reset(revenueData);
            dashboard['today_revenue'] = revenueData['today_revenue'] ?? dashboard['today_revenue'] ?? 0;
            dashboard['month_revenue'] = revenueData['month_revenue'] ?? dashboard['month_revenue'] ?? 0;
            dashboard['total_revenue'] = revenueData['total_revenue'] ?? dashboard['total_revenue'] ?? 0;
          });
        }
      } else {
        final failed = results.firstWhere((r) => r.statusCode != 200);
        if (mounted) showMessage(context, errorMessage(failed));
      }
    } catch (_) {
      if (mounted) {
        showMessage(context, 'Could not load operator data. Check Laravel server and API.');
      }
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> logout() => performLogout(context);

  Widget sectionTitle(
    String title, {
    String? subtitle,
    Widget? action,
  }) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 15),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 19,
                      fontWeight: FontWeight.w800,
                      color: navy,
                    ),
                  ),
                  if (subtitle != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: const TextStyle(fontSize: 12, color: muted),
                    ),
                  ],
                ],
              ),
            ),
            if (action != null) action,
          ],
        ),
      );

  Widget statusChip(String status) {
    final value = status.toLowerCase();

    final good = [
      'approved',
      'confirmed',
      'successful',
      'paid',
      'available',
    ].contains(value);

    final bad = [
      'rejected',
      'cancelled',
      'failed',
      'maintenance',
    ].contains(value);

    final color = good
        ? const Color(0xFF168653)
        : bad
            ? const Color(0xFFB54747)
            : const Color(0xFFB7791F);

    final background = good
        ? const Color(0xFFE6F7EF)
        : bad
            ? const Color(0xFFFFEAEA)
            : const Color(0xFFFFF3DF);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        status.toUpperCase(),
        style: TextStyle(
          fontSize: 9,
          fontWeight: FontWeight.w800,
          color: color,
        ),
      ),
    );
  }

  Widget statCard(
    String title,
    dynamic value,
    IconData icon,
    Color accent,
  ) =>
      Container(
        constraints: const BoxConstraints(minHeight: 132),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE8EDF6)),
          boxShadow: [
            BoxShadow(
              color: navy.withOpacity(.045),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 37,
              height: 37,
              decoration: BoxDecoration(
                color: accent.withOpacity(.11),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: accent, size: 20),
            ),
            const SizedBox(height: 10),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(
                value is String ? value : valueOf(value, '0'),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: navy,
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 10, color: muted),
            ),
          ],
        ),
      );

  // Improved location card.
  // Tapping the card still opens the existing slot management screen.
  Widget locationCard(Map<String, dynamic> item) {
    final status = valueOf(item['status'], 'unknown');
    final slotCount = valueOf(item['parking_slots_count'], '0');

    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => OperatorParkingSlotsScreen(location: item),
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: const Color(0xFFE5ECF6)),
          boxShadow: [
            BoxShadow(
              color: navy.withOpacity(.045),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 8,
              decoration: const BoxDecoration(
                color: blue,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(20),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 49,
                        height: 49,
                        decoration: BoxDecoration(
                          color: const Color(0xFFEAF0FF),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: const Icon(
                          Icons.local_parking_rounded,
                          color: blue,
                          size: 27,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              valueOf(item['name'], 'Parking Location'),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                                color: navy,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Row(
                              children: [
                                const Icon(
                                  Icons.location_on_outlined,
                                  size: 14,
                                  color: Color(0xFF0D9C87),
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  child: Text(
                                    valueOf(
                                      item['address'],
                                      'Address not available',
                                    ),
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(
                                      fontSize: 11,
                                      color: muted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const Icon(
                        Icons.chevron_right_rounded,
                        color: Color(0xFF9AA8BE),
                        size: 25,
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(height: 1, color: Color(0xFFEDF1F7)),
                  const SizedBox(height: 13),
                  Row(
                    children: [
                      Expanded(
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: const Color(0xFFEAF0FF),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: const Icon(
                                Icons.grid_view_rounded,
                                color: blue,
                                size: 17,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  slotCount,
                                  style: const TextStyle(
                                    color: navy,
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const Text(
                                  'Parking slots',
                                  style: TextStyle(fontSize: 10, color: muted),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      statusChip(status),
                    ],
                  ),
                  const SizedBox(height: 15),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEAF0FF),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.settings_rounded, color: blue, size: 16),
                        SizedBox(width: 7),
                        Text(
                          'Manage Parking Slots',
                          style: TextStyle(
                            color: blue,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                        SizedBox(width: 5),
                        Icon(Icons.arrow_forward_rounded, color: blue, size: 15),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Improved booking card with clearly separated information.
  Widget bookingCard(Map<String, dynamic> item) {
    final user = asMap(item['user']);
    final slot = asMap(item['parking_slot']);
    final location = asMap(slot['parking_location']);
    final payment = asMap(item['payment']);

    final status = valueOf(item['status'], 'pending');

    final bookingCode = valueOf(item['booking_code'], 'Booking');
    final customerName = valueOf(user['name'], 'Customer');
    final vehicleNumber = valueOf(item['vehicle_number'], '-');
    final vehicleType = valueOf(item['vehicle_type'], '-');
    final locationName = valueOf(location['name'], 'Location unavailable');
    final slotNumber = valueOf(
      slot['slot_number'] ?? slot['slot_name'],
      '-',
    );
    final paymentStatus = valueOf(payment['status'], 'unpaid');

    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(19),
        border: Border.all(color: const Color(0xFFE5ECF6)),
        boxShadow: [
          BoxShadow(
            color: navy.withOpacity(.045),
            blurRadius: 14,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 39,
                height: 39,
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF0FF),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.confirmation_number_rounded,
                  color: blue,
                  size: 21,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'BOOKING ID',
                      style: TextStyle(
                        fontSize: 9,
                        color: muted,
                        fontWeight: FontWeight.w700,
                        letterSpacing: .7,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      bookingCode,
                      style: const TextStyle(
                        fontSize: 13,
                        color: navy,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
              statusChip(status),
            ],
          ),
          const SizedBox(height: 15),
          const Divider(height: 1, color: Color(0xFFEDF1F7)),
          const SizedBox(height: 14),

          // Customer information
          _detailLine(
            Icons.person_outline_rounded,
            'Customer',
            customerName,
          ),
          _detailLine(
            Icons.directions_car_outlined,
            'Vehicle',
            '$vehicleNumber • $vehicleType',
          ),
          _detailLine(
            Icons.location_on_outlined,
            'Location',
            locationName,
          ),
          _detailLine(
            Icons.local_parking_outlined,
            'Parking slot',
            slotNumber,
          ),
          _detailLine(
            Icons.calendar_today_outlined,
            'Booking date',
            formatBookingDate(item['booking_date']),
          ),

          const SizedBox(height: 7),
          const Divider(height: 1, color: Color(0xFFEDF1F7)),
          const SizedBox(height: 13),

          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'TOTAL AMOUNT',
                      style: TextStyle(
                        fontSize: 9,
                        color: muted,
                        fontWeight: FontWeight.w700,
                        letterSpacing: .7,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      money(item['total_amount']),
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                        color: blue,
                      ),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  const Text(
                    'PAYMENT',
                    style: TextStyle(
                      fontSize: 9,
                      color: muted,
                      fontWeight: FontWeight.w700,
                      letterSpacing: .7,
                    ),
                  ),
                  const SizedBox(height: 5),
                  statusChip(paymentStatus),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _detailLine(IconData icon, String label, String value) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 11),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 17, color: blue),
            const SizedBox(width: 9),
            SizedBox(
              width: 83,
              child: Text(
                label,
                style: const TextStyle(fontSize: 11, color: muted),
              ),
            ),
            Expanded(
              child: Text(
                value,
                style: const TextStyle(
                  fontSize: 11,
                  color: navy,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      );

  Widget _emptyState(
    IconData icon,
    String title,
    String message,
  ) =>
      Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 30),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE8EDF6)),
        ),
        child: Column(
          children: [
            Icon(icon, size: 40, color: const Color(0xFF9AA8BE)),
            const SizedBox(height: 12),
            Text(
              title,
              style: const TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                color: navy,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, color: muted),
            ),
          ],
        ),
      );

  Widget overviewTab() => LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth > 650;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 15, 16, 25),
            children: [
              Container(
                padding: const EdgeInsets.all(21),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [
                      Color(0xFF142B5F),
                      Color(0xFF356AE6),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(22),
                  boxShadow: [
                    BoxShadow(
                      color: blue.withOpacity(.20),
                      blurRadius: 18,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'OPERATOR WORKSPACE',
                      style: TextStyle(
                        color: Colors.white70,
                        fontSize: 10,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.1,
                      ),
                    ),
                    const SizedBox(height: 13),
                    Text(
                      'Hello, ${valueOf(loggedInUser?['name'], 'Operator')}!',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 7),
                    const Text(
                      'Here is what is happening with your parking locations today.',
                      style: TextStyle(
                        color: Color(0xFFDCE6FF),
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 17),
                    Row(
                      children: [
                        const Icon(
                          Icons.location_on_rounded,
                          color: Colors.white,
                          size: 16,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${valueOf(dashboard['assigned_locations'], '0')} assigned location(s)',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 23),
              sectionTitle(
                'Parking Overview',
                subtitle: 'A quick look at your performance',
              ),
              GridView.count(
                crossAxisCount: wide ? 3 : 2,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: wide ? 1.35 : 1.05,
                crossAxisSpacing: 11,
                mainAxisSpacing: 11,
                children: [
                  statCard(
                    'Assigned Locations',
                    dashboard['assigned_locations'],
                    Icons.location_city_rounded,
                    blue,
                  ),
                  statCard(
                    'Total Parking Slots',
                    dashboard['total_slots'],
                    Icons.local_parking_rounded,
                    const Color(0xFF8B5CF6),
                  ),
                  statCard(
                    'Total Bookings',
                    dashboard['total_bookings'],
                    Icons.calendar_month_rounded,
                    const Color(0xFF0D9C87),
                  ),
                  statCard(
                    'Confirmed',
                    dashboard['confirmed_bookings'],
                    Icons.check_circle_rounded,
                    const Color(0xFF16A36A),
                  ),
                  statCard(
                    'Cancelled',
                    dashboard['cancelled_bookings'],
                    Icons.cancel_rounded,
                    const Color(0xFFE16B6B),
                  ),
                  statCard(
                    'Total Revenue',
                    money(dashboard['total_revenue']),
                    Icons.account_balance_wallet_rounded,
                    const Color(0xFFE29A28),
                  ),
                ],
              ),
              const SizedBox(height: 23),
              sectionTitle(
                'My Assigned Locations',
                subtitle: 'Parking areas managed by you',
                action: TextButton(
                  onPressed: () {
                    setState(() => selectedTab = 'Locations');
                  },
                  child: const Text('View all'),
                ),
              ),
              if (locations.isEmpty)
                _emptyState(
                  Icons.location_off_outlined,
                  'No locations assigned',
                  'Your assigned parking locations will appear here.',
                )
              else
                ...locations.take(3).map(
                  (raw) => locationCard(asMap(raw)),
                ),
            ],
          );
        },
      );

  Widget locationsTab() => ListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 25),
        children: [
          sectionTitle(
            'My Parking Locations',
            subtitle: '${locations.length} assigned parking location(s)',
          ),
          if (locations.isEmpty)
            _emptyState(
              Icons.location_off_outlined,
              'No locations assigned',
              'Please contact the Super Admin if you think this is a mistake.',
            ),
          ...locations.map((raw) => locationCard(asMap(raw))),
        ],
      );

  void _refreshRows() => setState(() {});

  Widget bookingsTab() => pagedListView(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 25),
        list: bookings,
        onChanged: _refreshRows,
        header: [
          sectionTitle(
            'Booking Management',
            subtitle: '${bookings.total} booking(s) from your locations',
          ),
        ],
        empty: _emptyState(
          Icons.event_busy_rounded,
          'No bookings yet',
          'New customer bookings will appear here.',
        ),
        itemBuilder: bookingCard,
      );

  Widget revenueTab() => pagedListView(
        padding: const EdgeInsets.all(16),
        list: payments,
        onChanged: _refreshRows,
        header: [
          sectionTitle(
            'Revenue Overview',
            subtitle: 'Revenue from your assigned parking locations',
          ),
          revenueSummaryCards(
            today: dashboard['today_revenue'],
            month: dashboard['month_revenue'],
            total: dashboard['total_revenue'],
          ),
          const SizedBox(height: 22),
          sectionTitle(
            'Payment History',
            subtitle: 'Successful payments received',
          ),
        ],
        empty: _emptyState(
          Icons.payments_outlined,
          'No payments yet',
          'Successful customer payments will appear here.',
        ),
        itemBuilder: paymentRow,
      );

  Widget paymentRow(Map<String, dynamic> payment) {
            final booking = asMap(payment['booking']);
            final user = asMap(booking['user']);
            final slot = asMap(booking['parking_slot']);
            final location = asMap(slot['parking_location']);

            return Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: const Color(0xFFE8EDF6)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 43,
                    height: 43,
                    decoration: BoxDecoration(
                      color: const Color(0xFFE6F7EF),
                      borderRadius: BorderRadius.circular(13),
                    ),
                    child: const Icon(Icons.check_rounded, color: Color(0xFF168653)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          valueOf(user['name'], 'Customer'),
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: navy),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${valueOf(payment['payment_method'], '-').toUpperCase()} • ${valueOf(location['name'], 'Parking Location')}',
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 10, color: muted),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    money(payment['amount']),
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: Color(0xFF168653)),
                  ),
                ],
              ),
            );
  }

  @override
  Widget build(BuildContext context) {
    final tabs = [
      'Overview',
      'Locations',
      'Bookings',
      'Revenue',
    ];

    final icons = [
      Icons.dashboard_rounded,
      Icons.location_on_rounded,
      Icons.calendar_month_rounded,
      Icons.payments_rounded,
    ];

    final index = tabs.indexOf(selectedTab);

    Widget content;

    switch (selectedTab) {
      case 'Locations':
        content = locationsTab();
        break;
      case 'Bookings':
        content = bookingsTab();
        break;
      case 'Revenue':
        content = revenueTab();
        break;
      default:
        content = overviewTab();
    }

    return Scaffold(
      backgroundColor: page,
      appBar: AppBar(
        backgroundColor: Colors.white,
        foregroundColor: navy,
        elevation: 0,
        titleSpacing: 18,
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: const Color(0xFFEAF0FF),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(
                Icons.local_parking_rounded,
                color: blue,
                size: 21,
              ),
            ),
            const SizedBox(width: 10),
            const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'ParkEase',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: navy,
                  ),
                ),
                Text(
                  'OPERATOR PANEL',
                  style: TextStyle(
                    fontSize: 8,
                    letterSpacing: 1.1,
                    color: Color(0xFF8794AA),
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'Refresh data',
            onPressed: loadOperatorData,
            icon: const Icon(Icons.refresh_rounded),
          ),
          IconButton(
            tooltip: 'Logout',
            onPressed: logout,
            icon: const Icon(Icons.logout_rounded),
          ),
          const SizedBox(width: 5),
        ],
      ),
      body: loading
          ? const Center(
              child: CircularProgressIndicator(color: blue),
            )
          : Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 950),
                child: content,
              ),
            ),
      bottomNavigationBar: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: navy.withOpacity(.07),
              blurRadius: 15,
              offset: const Offset(0, -4),
            ),
          ],
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(8, 7, 8, 5),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: List.generate(tabs.length, (i) {
                final active = index == i;

                return Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () {
                      setState(() => selectedTab = tabs[i]);
                    },
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      decoration: BoxDecoration(
                        color: active
                            ? const Color(0xFFEAF0FF)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            icons[i],
                            size: 20,
                            color: active
                                ? blue
                                : const Color(0xFF8A97AC),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            tabs[i],
                            maxLines: 1,
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: active
                                  ? FontWeight.w800
                                  : FontWeight.w600,
                              color: active
                                  ? blue
                                  : const Color(0xFF8A97AC),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ),
      ),
    );
  }
}


// -----------------------------------------------------------------------------
// SUPER ADMIN DASHBOARD - connected to all six tested Super Admin GET APIs.
// -----------------------------------------------------------------------------

class SuperAdminNoticeScreen extends StatefulWidget {
  const SuperAdminNoticeScreen({super.key});

  @override
  State<SuperAdminNoticeScreen> createState() => _SuperAdminNoticeScreenState();
}

class _SuperAdminNoticeScreenState extends State<SuperAdminNoticeScreen> {
  Map<String, dynamic> dashboard = {};
  List<dynamic> locations = [];
  List<dynamic> operators = [];
  List<dynamic> customers = [];
  final PagedList bookings = PagedList('/super-admin/bookings', 'bookings');
  final PagedList payments = PagedList('/super-admin/revenue', 'payments');
  bool loading = true;
  String selectedTab = 'Overview';

  static const Color navy = Color(0xFF142B5F);
  static const Color blue = Color(0xFF356AE6);
  static const Color page = Color(0xFFF3F6FC);

  @override
  void initState() {
    super.initState();
    loadSuperAdminData();
  }

  /// Loads every section, or only the ones named in [only] after an action.
  Future<void> loadSuperAdminData({Set<String>? only}) async {
    if (mounted) setState(() => loading = true);
    try {
      final endpoints = <String, String>{
        'dashboard': '/super-admin/dashboard',
        'locations': '/super-admin/locations',
        'operators': '/super-admin/operators',
        'customers': '/super-admin/customers',
        'bookings': pagedEndpoint('/super-admin/bookings'),
        'revenue': pagedEndpoint('/super-admin/revenue'),
      };
      final names = endpoints.keys
          .where((name) => only == null || only.contains(name))
          .toList();
      final results = await Future.wait(
        names.map((name) => apiRequest(endpoints[name]!)),
      );
      final failed = results.where((r) => r.statusCode != 200).toList();
      if (failed.isNotEmpty) {
        if (mounted) showMessage(context, errorMessage(failed.first));
        return;
      }
      final data = <String, Map<String, dynamic>>{
        for (var i = 0; i < names.length; i++)
          names[i]: decodeResponse(results[i]),
      };
      if (!mounted) return;
      setState(() {
        // Dashboard endpoint returns its statistics at the top level.
        final dashData = data['dashboard'];
        if (dashData != null) dashboard = dashData;
        final locationData = data['locations'];
        if (locationData != null) locations = asList(locationData['locations']);
        final operatorData = data['operators'];
        if (operatorData != null) operators = asList(operatorData['operators']);
        final customerData = data['customers'];
        if (customerData != null) customers = asList(customerData['customers']);
        final bookingData = data['bookings'];
        if (bookingData != null) bookings.reset(bookingData);
        final revenueData = data['revenue'];
        if (revenueData != null) {
          payments.reset(revenueData);
          dashboard['today_revenue'] = revenueData['today_revenue'] ?? dashboard['today_revenue'] ?? 0;
          dashboard['month_revenue'] = revenueData['month_revenue'] ?? dashboard['month_revenue'] ?? 0;
          dashboard['total_revenue'] = revenueData['total_revenue'] ?? dashboard['total_revenue'] ?? 0;
        }
      });
    } catch (_) {
      if (mounted) showMessage(context, 'Could not load Super Admin data. Check Laravel server and API.');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> logout() => performLogout(context);

  Future<void> addParkingLocation() async {
    final formKey = GlobalKey<FormState>();
    final name = TextEditingController();
    final address = TextEditingController();
    final city = TextEditingController(text: 'Kathmandu');
    final contact = TextEditingController();
    final description = TextEditingController();
    bool saving = false;
    try {
      await showDialog<void>(
        context: context,
        barrierDismissible: !saving,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, refreshDialog) => AlertDialog(
            backgroundColor: Colors.white,
            title: const Text('Add Parking Location'),
            content: SizedBox(
              width: 440,
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    TextFormField(controller: name, textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(labelText: 'Location name', hintText: 'e.g. New Baneshwor Parking'),
                      validator: (v) => (v == null || v.trim().length < 2) ? 'Enter a location name.' : null),
                    const SizedBox(height: 10),
                    TextFormField(controller: address, textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(labelText: 'Address'),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter the address.' : null),
                    const SizedBox(height: 10),
                    TextFormField(controller: city, textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(labelText: 'City'),
                      validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter the city.' : null),
                    const SizedBox(height: 10),
                    TextFormField(controller: contact, keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(labelText: 'Contact number (optional)')),
                    const SizedBox(height: 10),
                    TextFormField(controller: description, maxLines: 3,
                      decoration: const InputDecoration(labelText: 'Description (optional)')),
                  ]),
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: saving ? null : () => Navigator.pop(dialogContext), child: const Text('Cancel')),
              ElevatedButton.icon(
                onPressed: saving ? null : () async {
                  if (!formKey.currentState!.validate()) return;
                  refreshDialog(() => saving = true);
                  try {
                    final response = await apiRequest('/super-admin/locations', method: 'POST', body: {
                      'name': name.text.trim(), 'address': address.text.trim(), 'city': city.text.trim(),
                      'contact_number': contact.text.trim().isEmpty ? null : contact.text.trim(),
                      'description': description.text.trim().isEmpty ? null : description.text.trim(),
                    });
                    if (response.statusCode == 201) {
                      if (dialogContext.mounted) Navigator.pop(dialogContext);
                      if (mounted) showMessage(this.context, decodeResponse(response)['message']?.toString() ?? 'Parking location created.');
                      await loadSuperAdminData(only: {'dashboard', 'locations'});
                    } else {
                      if (dialogContext.mounted) {
                        showMessage(dialogContext, errorMessage(response));
                        refreshDialog(() => saving = false);
                      }
                    }
                  } catch (_) {
                    if (dialogContext.mounted) {
                      showMessage(dialogContext, 'Could not create the location. Check your connection.');
                      refreshDialog(() => saving = false);
                    }
                  }
                },
                icon: saving ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.add_location_alt_outlined),
                label: Text(saving ? 'Saving...' : 'Create Location'),
              ),
            ],
          ),
        ),
      );
    } finally {
      name.dispose(); address.dispose(); city.dispose(); contact.dispose(); description.dispose();
    }
  }

  Future<void> addOperatorAccount() async {
    final formKey = GlobalKey<FormState>();
    final name = TextEditingController();
    final email = TextEditingController();
    final password = TextEditingController();
    final confirmation = TextEditingController();
    bool saving = false;
    bool obscurePassword = true;
    bool obscureConfirmation = true;
    try {
      await showDialog<void>(
        context: context,
        builder: (dialogContext) => StatefulBuilder(
          builder: (dialogContext, refreshDialog) => AlertDialog(
            backgroundColor: Colors.white,
            title: const Text('Create Operator Account'),
            content: SizedBox(
              width: 440,
              child: Form(
                key: formKey,
                child: SingleChildScrollView(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    TextFormField(controller: name, textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(labelText: 'Operator full name'),
                      validator: (v) => (v == null || v.trim().split(RegExp(r'\s+')).length < 2) ? 'Enter the operator full name.' : null),
                    const SizedBox(height: 10),
                    TextFormField(controller: email, keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(labelText: 'Email address'),
                      validator: (v) => (v == null || !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]{2,}$').hasMatch(v.trim())) ? 'Enter a valid email address.' : null),
                    const SizedBox(height: 10),
                    TextFormField(controller: password, obscureText: obscurePassword,
                      decoration: InputDecoration(labelText: 'Password', suffixIcon: IconButton(
                        onPressed: () => refreshDialog(() => obscurePassword = !obscurePassword),
                        icon: Icon(obscurePassword ? Icons.visibility_off : Icons.visibility))),
                      validator: (v) => (v == null || v.length < 8 || !RegExp(r'[A-Z]').hasMatch(v) || !RegExp(r'[a-z]').hasMatch(v) || !RegExp(r'\d').hasMatch(v) || !RegExp(r'[^A-Za-z0-9]').hasMatch(v))
                        ? 'Use 8+ characters with uppercase, lowercase, number and symbol.' : null),
                    const SizedBox(height: 10),
                    TextFormField(controller: confirmation, obscureText: obscureConfirmation,
                      decoration: InputDecoration(labelText: 'Confirm password', suffixIcon: IconButton(
                        onPressed: () => refreshDialog(() => obscureConfirmation = !obscureConfirmation),
                        icon: Icon(obscureConfirmation ? Icons.visibility_off : Icons.visibility))),
                      validator: (v) => v != password.text ? 'Passwords do not match.' : null),
                    const SizedBox(height: 8),
                    const Align(alignment: Alignment.centerLeft,
                      child: Text('After creating the account, use Assign / Manage Locations to assign parking places.',
                        style: TextStyle(fontSize: 11, color: Color(0xFF7B879D)))),
                  ]),
                ),
              ),
            ),
            actions: [
              TextButton(onPressed: saving ? null : () => Navigator.pop(dialogContext), child: const Text('Cancel')),
              ElevatedButton.icon(
                onPressed: saving ? null : () async {
                  if (!formKey.currentState!.validate()) return;
                  refreshDialog(() => saving = true);
                  try {
                    final response = await apiRequest('/super-admin/operators', method: 'POST', body: {
                      'name': name.text.trim(), 'email': email.text.trim().toLowerCase(),
                      'password': password.text, 'password_confirmation': confirmation.text,
                    });
                    if (response.statusCode == 201) {
                      if (dialogContext.mounted) Navigator.pop(dialogContext);
                      if (mounted) showMessage(this.context, decodeResponse(response)['message']?.toString() ?? 'Operator account created.');
                      await loadSuperAdminData(only: {'dashboard', 'operators'});
                    } else {
                      if (dialogContext.mounted) {
                        showMessage(dialogContext, errorMessage(response));
                        refreshDialog(() => saving = false);
                      }
                    }
                  } catch (_) {
                    if (dialogContext.mounted) {
                      showMessage(dialogContext, 'Could not create the operator account. Check your connection.');
                      refreshDialog(() => saving = false);
                    }
                  }
                },
                icon: saving ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.person_add_alt_1),
                label: Text(saving ? 'Creating...' : 'Create Operator'),
              ),
            ],
          ),
        ),
      );
    } finally {
      name.dispose(); email.dispose(); password.dispose(); confirmation.dispose();
    }
  }

  Widget sectionTitle(String title, {String? subtitle}) => Padding(
    padding: const EdgeInsets.only(bottom: 13),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: navy)),
      if (subtitle != null) ...[
        const SizedBox(height: 3),
        Text(subtitle, style: const TextStyle(fontSize: 12, color: Color(0xFF7B879D))),
      ],
    ]),
  );

  // Keep card content within its grid cell on compact Android screens.
  Widget statCard(String title, dynamic value, IconData icon, Color accent) => Container(
    constraints: const BoxConstraints(minHeight: 132),
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFE8EDF6))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
      Container(width: 36, height: 36,
        decoration: BoxDecoration(color: accent.withOpacity(.10), borderRadius: BorderRadius.circular(11)),
        child: Icon(icon, color: accent, size: 21)),
      const SizedBox(height: 9),
      FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft,
        child: Text(value is String ? value : valueOf(value, '0'), maxLines: 1,
          style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: navy))),
      const SizedBox(height: 3),
      Text(title, maxLines: 2, overflow: TextOverflow.ellipsis,
        style: const TextStyle(fontSize: 10, height: 1.15, color: Color(0xFF7B879D))),
    ]),
  );

  Widget statusChip(String status) {
    final normalized = status.toLowerCase();
    final good = normalized == 'approved' || normalized == 'confirmed' || normalized == 'successful' || normalized == 'paid';
    final bad = normalized == 'rejected' || normalized == 'cancelled' || normalized == 'refunded';
    final color = good ? const Color(0xFF168653) : bad ? const Color(0xFFB54747) : const Color(0xFFB7791F);
    final fill = good ? const Color(0xFFE6F7EF) : bad ? const Color(0xFFFFEAEA) : const Color(0xFFFFF3DF);
    return Container(padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(20)),
      child: Text(status.toUpperCase(), style: TextStyle(fontSize: 9, fontWeight: FontWeight.w800, color: color)));
  }

  Widget infoCard({required String title, required List<Widget> lines, String? status}) => Container(
    margin: const EdgeInsets.only(bottom: 11),
    padding: const EdgeInsets.all(15),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16),
      border: Border.all(color: const Color(0xFFE8EDF6))),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Row(children: [
        Expanded(child: Text(title, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: navy))),
        if (status != null) statusChip(status),
      ]),
      const Divider(height: 20),
      ...lines,
    ]),
  );

  Widget infoLine(String label, dynamic value) => Padding(
    padding: const EdgeInsets.only(bottom: 7),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 105, child: Text(label, style: const TextStyle(fontSize: 11, color: Color(0xFF7B879D)))),
      Expanded(child: Text(valueOf(value, '-'), style: const TextStyle(fontSize: 11, color: navy, fontWeight: FontWeight.w600))),
    ]),
  );

  Widget overviewTab() => ListView(padding: const EdgeInsets.all(16), children: [
    Container(padding: const EdgeInsets.all(21),
      decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF142B5F), Color(0xFF356AE6)]),
        borderRadius: BorderRadius.circular(20)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('SUPER ADMIN WORKSPACE', style: TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1)),
        const SizedBox(height: 12),
        Text('Welcome, ${valueOf(loggedInUser?['name'], 'Administrator')}!',
          style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        const Text('Manage all parking locations, users, bookings and revenue from one place.',
          style: TextStyle(color: Colors.white70, fontSize: 12)),
      ]),
    ),
    const SizedBox(height: 22),
    sectionTitle('System Overview', subtitle: 'Centralized parking network statistics'),
    GridView.count(crossAxisCount: MediaQuery.of(context).size.width > 650 ? 3 : 2,
      shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
      childAspectRatio: 1.25, crossAxisSpacing: 10, mainAxisSpacing: 10,
      children: [
        statCard('Customers', dashboard['total_customers'], Icons.people_alt, blue),
        statCard('Operators', dashboard['total_operators'], Icons.badge, const Color(0xFF8B5CF6)),
        statCard('Locations', dashboard['total_locations'], Icons.location_city, const Color(0xFF0D9C87)),
        statCard('Approved Locations', dashboard['approved_locations'], Icons.verified, const Color(0xFF16A36A)),
        statCard('Pending Locations', dashboard['pending_locations'], Icons.pending_actions, const Color(0xFFE29A28)),
        statCard('Parking Slots', dashboard['total_slots'], Icons.local_parking, const Color(0xFF64748B)),
        statCard('Total Bookings', dashboard['total_bookings'], Icons.calendar_month, blue),
        statCard('Confirmed', dashboard['confirmed_bookings'], Icons.check_circle, const Color(0xFF16A36A)),
        statCard('Cancelled', dashboard['cancelled_bookings'], Icons.cancel, const Color(0xFFE16B6B)),
      ]),
    const SizedBox(height: 12),
    Container(padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(color: const Color(0xFFE6F7EF), borderRadius: BorderRadius.circular(16)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('TOTAL REVENUE', style: TextStyle(color: Color(0xFF168653), fontWeight: FontWeight.w800, fontSize: 11)),
        const SizedBox(height: 7),
        Text(money(dashboard['total_revenue']), style: const TextStyle(color: Color(0xFF126B46), fontSize: 27, fontWeight: FontWeight.w900)),
      ]),
    ),
    const SizedBox(height: 22),
    sectionTitle('Recent Locations', subtitle: 'Latest parking locations in the system'),
    ...locations.take(3).map((raw) {
      final item = asMap(raw);
      return infoCard(title: valueOf(item['name'], 'Parking Location'), status: valueOf(item['status'], 'unknown'),
        lines: [infoLine('Address', item['address']), infoLine('City', item['city']),
          infoLine('Parking slots', item['parking_slots_count'])]);
    }),
  ]);

  Future<void> changeLocationStatus(Map<String, dynamic> location, String action) async {
    final id = location['id'];
    if (id == null) return;
    try {
      final response = await apiRequest('/super-admin/locations/$id/$action', method: 'POST');
      if (response.statusCode == 200) {
        if (mounted) showMessage(context, decodeResponse(response)['message']?.toString() ?? 'Location updated.');
        await loadSuperAdminData(only: {'dashboard', 'locations'});
      } else if (mounted) {
        showMessage(context, errorMessage(response));
      }
    } catch (_) {
      if (mounted) showMessage(context, 'Could not update this location.');
    }
  }

  Future<void> assignLocations(Map<String, dynamic> operator) async {
    final operatorId = operator['id'];
    if (operatorId == null) return;
    final approvedLocations = locations.map(asMap)
        .where((item) => valueOf(item['status']).toLowerCase() == 'approved').toList();
    final assigned = asList(operator['assigned_parking_locations']);
    final selected = assigned.map((item) => valueOf(asMap(item)['id'])).toSet();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, refreshDialog) => AlertDialog(
          backgroundColor: Colors.white,
          title: Text('Assign locations to ${valueOf(operator['name'], 'operator')}'),
          content: SizedBox(
            width: 420,
            child: approvedLocations.isEmpty
                ? const Text('There are no approved parking locations to assign.')
                : SingleChildScrollView(
                    child: Column(mainAxisSize: MainAxisSize.min, children: approvedLocations.map((location) {
                      final id = valueOf(location['id']);
                      return CheckboxListTile(
                        contentPadding: EdgeInsets.zero,
                        value: selected.contains(id),
                        title: Text(valueOf(location['name'], 'Parking Location')),
                        subtitle: Text(valueOf(location['address'], '')),
                        onChanged: (checked) => refreshDialog(() {
                          if (checked == true) { selected.add(id); } else { selected.remove(id); }
                        }),
                      );
                    }).toList()),
                  ),
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('Cancel')),
            ElevatedButton(
              onPressed: approvedLocations.isEmpty ? null : () async {
                final ids = selected.map((id) => int.tryParse(id)).whereType<int>().toList();
                try {
                  final response = await apiRequest('/super-admin/operators/$operatorId/assign-locations', method: 'POST', body: {'locations': ids});
                  if (response.statusCode == 200) {
                    if (dialogContext.mounted) Navigator.pop(dialogContext);
                    if (mounted) showMessage(this.context, decodeResponse(response)['message']?.toString() ?? 'Locations assigned.');
                    await loadSuperAdminData(only: {'operators'});
                  } else if (dialogContext.mounted) {
                    showMessage(dialogContext, errorMessage(response));
                  }
                } catch (_) {
                  if (dialogContext.mounted) {
                    showMessage(dialogContext, 'Could not save assignments. Check your connection.');
                  }
                }
              },
              child: const Text('Save Assignments'),
            ),
          ],
        ),
      ),
    );
  }

  Widget locationsTab() => ListView(padding: const EdgeInsets.all(16), children: [
    Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
      Expanded(child: sectionTitle('Parking Locations', subtitle: '${locations.length} location(s) across the system')),
      const SizedBox(width: 8),
      ElevatedButton.icon(onPressed: addParkingLocation, icon: const Icon(Icons.add_location_alt_outlined, size: 18),
        label: const Text('Add Location'), style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12))),
    ]),
    ...locations.map((raw) {
      final item = asMap(raw);
      final status = valueOf(item['status'], 'pending').toLowerCase();
      return Container(
        margin: const EdgeInsets.only(bottom: 11), padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE8EDF6))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [Expanded(child: Text(valueOf(item['name'], 'Parking Location'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: navy))), statusChip(status)]),
          const Divider(height: 20),
          infoLine('Address', item['address']), infoLine('City', item['city']),
          infoLine('Contact', item['contact_number']), infoLine('Slots', item['parking_slots_count']),
          infoLine('Created', formatBookingDate(item['created_at'])),
          if (status == 'pending') ...[
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: OutlinedButton.icon(
                onPressed: () => changeLocationStatus(item, 'reject'),
                icon: const Icon(Icons.close, color: Color(0xFFB54747)),
                label: const Text('Reject', style: TextStyle(color: Color(0xFFB54747))),
              )),
              const SizedBox(width: 10),
              Expanded(child: ElevatedButton.icon(
                onPressed: () => changeLocationStatus(item, 'approve'),
                icon: const Icon(Icons.check), label: const Text('Approve'),
              )),
            ]),
          ],
        ]),
      );
    }),
    if (locations.isEmpty) const Center(child: Padding(padding: EdgeInsets.all(25), child: Text('No parking locations found.'))),
  ]);

  Widget operatorsTab() => ListView(padding: const EdgeInsets.all(16), children: [
    Row(crossAxisAlignment: CrossAxisAlignment.center, children: [
      Expanded(child: sectionTitle('Parking Operators', subtitle: '${operators.length} operator(s) registered')),
      const SizedBox(width: 8),
      ElevatedButton.icon(onPressed: addOperatorAccount, icon: const Icon(Icons.person_add_alt_1, size: 18),
        label: const Text('Add Operator'), style: ElevatedButton.styleFrom(padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12))),
    ]),
    ...operators.map((raw) {
      final item = asMap(raw);
      final assigned = asList(item['assigned_parking_locations']);
      final assignedNames = assigned.map((e) => valueOf(asMap(e)['name'])).where((e) => e.isNotEmpty).join(', ');
      return Container(
        margin: const EdgeInsets.only(bottom: 11), padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE8EDF6))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(valueOf(item['name'], 'Operator'), style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800, color: navy)),
          const Divider(height: 20),
          infoLine('Email', item['email']),
          infoLine('Role', valueOf(item['role'], 'operator').toUpperCase()),
          infoLine('Assigned places', assignedNames.isEmpty ? 'None' : assignedNames),
          infoLine('Joined', formatBookingDate(item['created_at'])),
          const SizedBox(height: 8),
          SizedBox(width: double.infinity, child: OutlinedButton.icon(
            onPressed: () => assignLocations(item),
            icon: const Icon(Icons.assignment_ind_outlined),
            label: const Text('Assign / Manage Locations'),
          )),
        ]),
      );
    }),
    if (operators.isEmpty) const Center(child: Padding(padding: EdgeInsets.all(25), child: Text('No operators found.'))),
  ]);

  Widget customersTab() => ListView.builder(
    padding: const EdgeInsets.all(16),
    itemCount: customers.isEmpty ? 2 : customers.length + 1,
    itemBuilder: (context, index) {
      if (index == 0) {
        return sectionTitle('Customers', subtitle: '${customers.length} customer account(s)');
      }
      if (customers.isEmpty) {
        return const Center(child: Padding(padding: EdgeInsets.all(25), child: Text('No customers found.')));
      }
      final item = asMap(customers[index - 1]);
      return infoCard(title: valueOf(item['name'], 'Customer'),
        lines: [
          infoLine('Email', item['email']),
          infoLine('Bookings', item['bookings_count']),
          infoLine('Joined', formatBookingDate(item['created_at'])),
        ]);
    },
  );

  void _refreshRows() => setState(() {});

  Widget bookingsTab() => pagedListView(
    padding: const EdgeInsets.all(16),
    list: bookings,
    onChanged: _refreshRows,
    header: [
      sectionTitle('All Bookings', subtitle: '${bookings.total} booking(s) across all locations'),
    ],
    empty: const Center(child: Padding(padding: EdgeInsets.all(25), child: Text('No bookings found.'))),
    itemBuilder: bookingInfoCard,
  );

  Widget bookingInfoCard(Map<String, dynamic> item) {
      final user = asMap(item['user']);
      final slot = asMap(item['parking_slot']);
      final location = asMap(slot['parking_location']);
      final payment = asMap(item['payment']);
      return infoCard(title: valueOf(item['booking_code'], 'Booking'), status: valueOf(item['status'], 'unknown'),
        lines: [
          infoLine('Customer', user['name']), infoLine('Email', user['email']),
          infoLine('Location', location['name']), infoLine('Slot', slot['slot_number']),
          infoLine('Vehicle', '${valueOf(item['vehicle_number'], '-')} (${valueOf(item['vehicle_type'], '-')})'),
          infoLine('Date', formatBookingDate(item['booking_date'])),
          infoLine('Time', '${valueOf(item['start_time'], '-')} - ${valueOf(item['end_time'], '-')}'),
          infoLine('Amount', money(item['total_amount'])),
          infoLine('Payment', valueOf(payment['status'], 'unpaid')),
        ]);
  }

  Widget revenueTab() => pagedListView(
    padding: const EdgeInsets.all(16),
    list: payments,
    onChanged: _refreshRows,
    header: [
      sectionTitle(
        'Revenue Overview',
        subtitle: 'Combined revenue across all parking locations',
      ),
      revenueSummaryCards(
        today: dashboard['today_revenue'],
        month: dashboard['month_revenue'],
        total: dashboard['total_revenue'],
      ),
      const SizedBox(height: 22),
      sectionTitle('Payment Records', subtitle: 'Payment method, booking and transaction details'),
    ],
    empty: const Center(child: Padding(padding: EdgeInsets.all(25), child: Text('No payment records found.'))),
    itemBuilder: paymentInfoCard,
  );

  Widget paymentInfoCard(Map<String, dynamic> item) {
      final booking = asMap(item['booking']);
      final user = asMap(booking['user']);
      final slot = asMap(booking['parking_slot']);
      final location = asMap(slot['parking_location']);
      return infoCard(title: valueOf(booking['booking_code'], 'Payment #${valueOf(item['id'])}'),
        status: valueOf(item['status'], 'unknown'),
        lines: [
          infoLine('Customer', user['name']),
          infoLine('Location', location['name']),
          infoLine('Amount', money(item['amount'])),
          infoLine('Method', valueOf(item['payment_method'], '-').toUpperCase()),
          infoLine('Transaction', item['transaction_id']),
          infoLine('Paid at', formatBookingDate(item['paid_at'])),
        ]);
  }

  @override
  Widget build(BuildContext context) {
    final tabs = ['Overview', 'Locations', 'Operators', 'Customers', 'Bookings', 'Revenue'];
    final icons = [Icons.dashboard, Icons.location_city, Icons.badge, Icons.people, Icons.calendar_month, Icons.payments];
    final index = tabs.indexOf(selectedTab);
    Widget content;
    switch (selectedTab) {
      case 'Locations': content = locationsTab(); break;
      case 'Operators': content = operatorsTab(); break;
      case 'Customers': content = customersTab(); break;
      case 'Bookings': content = bookingsTab(); break;
      case 'Revenue': content = revenueTab(); break;
      default: content = overviewTab();
    }
    return Scaffold(
      backgroundColor: page,
      appBar: AppBar(
        backgroundColor: Colors.white, foregroundColor: navy, elevation: 0,
        title: const Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('ParkEase', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: navy)),
          Text('SUPER ADMIN PANEL', style: TextStyle(fontSize: 8, letterSpacing: 1.1, color: Color(0xFF8794AA), fontWeight: FontWeight.w700)),
        ]),
        actions: [
          IconButton(tooltip: 'Refresh', onPressed: loadSuperAdminData, icon: const Icon(Icons.refresh)),
          IconButton(tooltip: 'Logout', onPressed: logout, icon: const Icon(Icons.logout)),
        ],
      ),
      body: loading ? const Center(child: CircularProgressIndicator(color: blue))
        : Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 1000), child: content)),
      bottomNavigationBar: LayoutBuilder(builder: (context, constraints) {
        // On wider screens, show all six tabs at once. On narrow phones,
        // keep comfortable tab widths and allow horizontal scrolling.
        final itemWidth = constraints.maxWidth >= 600
            ? constraints.maxWidth / tabs.length
            : 100.0;
        return Container(
          color: Colors.white,
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(tabs.length, (i) {
                  final active = index == i;
                  return InkWell(
                    onTap: () => setState(() => selectedTab = tabs[i]),
                    child: Container(
                      width: itemWidth,
                      padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 5),
                      decoration: BoxDecoration(
                        color: active ? const Color(0xFFEAF0FF) : Colors.white,
                        border: Border(
                          top: BorderSide(
                            color: active ? blue : Colors.transparent,
                            width: 3,
                          ),
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            icons[i],
                            size: 19,
                            color: active ? blue : const Color(0xFF8A97AC),
                          ),
                          const SizedBox(height: 3),
                          Text(
                            tabs[i],
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 9,
                              fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                              color: active ? blue : const Color(0xFF8A97AC),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
          ),
        );
      }),
    );
  }
}

// -----------------------------------------------------------------------------
// MESSAGE HELPER
// -----------------------------------------------------------------------------

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
  );
}
