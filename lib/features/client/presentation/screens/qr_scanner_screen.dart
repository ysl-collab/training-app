import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:qr_flutter/qr_flutter.dart';
import '../../../../shared/models/trainer.dart';
import '../../../../shared/models/booking.dart';
import '../../../../shared/services/user_service.dart';
import '../../../../shared/services/booking_service.dart';
import '../../../../shared/widgets/brutalist_button.dart';
import '../../../../shared/widgets/brutalist_snackbar.dart';
import '../../../../core/constants/enums.dart';

class QrScannerScreen extends ConsumerStatefulWidget {
  const QrScannerScreen({super.key});

  @override
  ConsumerState<QrScannerScreen> createState() => _QrScannerScreenState();
}

class _QrScannerScreenState extends ConsumerState<QrScannerScreen> with WidgetsBindingObserver {
  late final MobileScannerController _controller;
  bool _scanned = false;
  bool _isTorchOn = false;
  bool _isCheckingPermission = true;
  bool _hasPermission = false;
  bool _isPermanentlyDenied = false;
  String? _cameraErrorMessage;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = MobileScannerController(
      detectionSpeed: DetectionSpeed.noDuplicates,
      facing: CameraFacing.back,
      torchEnabled: false,
      cameraResolution: const Size(1280, 720),
    );
    _checkPermissionAndInit();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkPermissionOnResume();
    }
  }

  Future<void> _checkPermissionAndInit() async {
    if (!mounted) return;
    setState(() {
      _isCheckingPermission = true;
      _cameraErrorMessage = null;
    });

    try {
      var status = await Permission.camera.status;

      if (!status.isGranted) {
        status = await Permission.camera.request();
      }

      if (!mounted) return;

      setState(() {
        _isCheckingPermission = false;
        _hasPermission = status.isGranted;
        _isPermanentlyDenied = status.isPermanentlyDenied;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isCheckingPermission = false;
        _cameraErrorMessage = e.toString();
      });
    }
  }

  Future<void> _checkPermissionOnResume() async {
    // Only re-check if permission wasn't already granted (e.g. user returned from Settings)
    if (!_hasPermission) {
      final status = await Permission.camera.status;
      if (status.isGranted && mounted) {
        setState(() {
          _hasPermission = true;
          _isCheckingPermission = false;
          _isPermanentlyDenied = false;
          _cameraErrorMessage = null;
        });
      }
    }
  }

  Future<void> _requestPermission() async {
    final status = await Permission.camera.request();
    if (status.isGranted) {
      if (mounted) {
        setState(() {
          _hasPermission = true;
          _isPermanentlyDenied = false;
          _cameraErrorMessage = null;
        });
      }
    } else if (status.isPermanentlyDenied) {
      if (mounted) {
        setState(() {
          _hasPermission = false;
          _isPermanentlyDenied = true;
        });
      }
      await openAppSettings();
    } else {
      if (mounted) {
        setState(() {
          _hasPermission = false;
          _isPermanentlyDenied = false;
        });
      }
    }
  }

  Future<void> _retryCamera() async {
    setState(() {
      _cameraErrorMessage = null;
    });
    try {
      await _controller.stop();
      await Future.delayed(const Duration(milliseconds: 250));
      await _controller.start();
    } catch (e) {
      if (mounted) {
        setState(() {
          _cameraErrorMessage = e.toString();
        });
      }
    }
  }

  void _onDetect(BarcodeCapture capture) {
    if (_scanned) return;
    for (final barcode in capture.barcodes) {
      final value = barcode.rawValue;
      if (value != null && value.trim().isNotEmpty) {
        _handleQrData(value.trim());
        break;
      }
    }
  }

  void _handleQrData(String rawValue) {
    if (_scanned) return;
    final cleanValue = rawValue.trim();
    if (cleanValue.isEmpty) return;

    // Haptic feedback to give immediate tactile response
    HapticFeedback.mediumImpact();

    // 1. Dynamic Check-in QR: trainbook://checkin?trainer=<id>&ts=...
    if (cleanValue.startsWith('trainbook://checkin')) {
      final uri = Uri.tryParse(cleanValue);
      final trainerId = uri?.queryParameters['trainer'] ?? '';
      _onDynamicCheckinScanned(trainerId);
      return;
    }

    // 2. Trainer Profile: trainbook://trainer/<id>
    if (cleanValue.startsWith('trainbook://trainer/')) {
      final trainerId = cleanValue.replaceFirst('trainbook://trainer/', '').split('?').first.trim();
      _onTrainerScanned(trainerId);
      return;
    }

    // 3. Client electronic pass: trainbook://client/pass?uid=<id>&name=<name>&...
    if (cleanValue.startsWith('trainbook://client/pass')) {
      final uri = Uri.tryParse(cleanValue);
      final uid = uri?.queryParameters['uid'] ?? '';
      final rawName = uri?.queryParameters['name'] ?? 'Спортсмен';
      final name = Uri.decodeComponent(rawName);
      _onClientPassScanned(uid: uid, name: name);
      return;
    }

    // 4. Member Card: TRAINING_MEMBER:<uid>:<name>:<timestamp>
    if (cleanValue.startsWith('TRAINING_MEMBER:')) {
      final parts = cleanValue.split(':');
      final uid = parts.length > 1 ? parts[1] : '';
      final name = parts.length > 2 ? parts[2] : 'Спортсмен';
      _onClientPassScanned(uid: uid, name: name);
      return;
    }

    // 5. Booking ticket: trainbook://ticket?id=<id>&... or BOOKING:<id>
    if (cleanValue.startsWith('trainbook://ticket') || cleanValue.startsWith('BOOKING:')) {
      _onBookingTicketScanned(cleanValue);
      return;
    }

    // 6. Direct trainer ID
    if (!cleanValue.contains('://') && !cleanValue.contains(' ') && cleanValue.length < 50) {
      _onTrainerScanned(cleanValue);
      return;
    }

    // 7. General Web link
    if (cleanValue.startsWith('http://') || cleanValue.startsWith('https://')) {
      _onUrlScanned(cleanValue);
      return;
    }

    // 8. Other text format
    _onGenericTextScanned(cleanValue);
  }

  void _onTrainerScanned(String trainerId) {
    if (trainerId.isEmpty) return;
    setState(() => _scanned = true);
    _controller.stop();

    BrutalistSnackbar.show(context, 'Тренер успешно найден!', isSuccess: true);
    if (context.canPop()) {
      context.pushReplacement('/trainer/$trainerId');
    } else {
      context.go('/trainer/$trainerId');
    }
  }

  void _onDynamicCheckinScanned(String trainerId) {
    setState(() => _scanned = true);
    _controller.stop();

    final trainers = ref.read(trainersStreamProvider).value ?? TrainerService.fallbackTrainers;
    final trainer = trainers.firstWhere(
      (t) => t.uid == trainerId,
      orElse: () => Trainer(
        uid: trainerId.isNotEmpty ? trainerId : 'trainer_volkov',
        name: 'Персональный тренер',
        email: '',
      ),
    );

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1C1C1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFF38383A),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_rounded, color: Colors.black, size: 36),
            ),
            const SizedBox(height: 16),
            const Text(
              'ЧЕК-ИН УСПЕШЕН',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white),
            ),
            const SizedBox(height: 6),
            Text(
              'Вы успешно подтвердили посещение тренировки у:\n${trainer.name}',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 14, color: Color(0xFF8E8E93), height: 1.4),
            ),
            const SizedBox(height: 24),
            BrutalistButton(
              label: 'ПЕРЕЙТИ В ПРОФИЛЬ ТРЕНЕРА',
              icon: Icons.person_rounded,
              onPressed: () {
                Navigator.pop(ctx);
                if (context.canPop()) {
                  context.pushReplacement('/trainer/${trainer.uid}');
                } else {
                  context.go('/trainer/${trainer.uid}');
                }
              },
              isFullWidth: true,
            ),
            const SizedBox(height: 10),
            BrutalistButton(
              label: 'ЗАКРЫТЬ',
              onPressed: () {
                Navigator.pop(ctx);
                if (context.canPop()) {
                  context.pop();
                }
              },
              isSecondary: true,
              isFullWidth: true,
            ),
          ],
        ),
      ),
    );
  }

  void _onClientPassScanned({required String uid, required String name}) {
    setState(() => _scanned = true);
    _controller.stop();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1C1C1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFF38383A),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            const CircleAvatar(
              radius: 32,
              backgroundColor: Colors.white,
              child: Icon(Icons.badge_outlined, color: Colors.black, size: 34),
            ),
            const SizedBox(height: 16),
            Text(
              name.toUpperCase(),
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white),
            ),
            const SizedBox(height: 4),
            Text(
              'ID КЛИЕНТА: $uid',
              style: const TextStyle(fontSize: 12, color: Color(0xFF8E8E93), letterSpacing: 0.5),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: const Color(0xFF2C2C2E),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_circle_rounded, color: Colors.greenAccent, size: 16),
                  SizedBox(width: 8),
                  Text(
                    'АКТИВЕН • ВХОД РАЗРЕШЁН',
                    style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w700),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            BrutalistButton(
              label: 'ПОДТВЕРДИТЬ ВХОД',
              onPressed: () {
                Navigator.pop(ctx);
                if (context.canPop()) {
                  context.pop();
                }
              },
              isFullWidth: true,
            ),
            const SizedBox(height: 10),
            BrutalistButton(
              label: 'СКАНИРОВАТЬ СНОВА',
              onPressed: () {
                Navigator.pop(ctx);
                setState(() => _scanned = false);
                _controller.start();
              },
              isSecondary: true,
              isFullWidth: true,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _onBookingTicketScanned(String raw) async {
    setState(() => _scanned = true);
    _controller.stop();

    String bookingId = '';
    if (raw.startsWith('trainbook://ticket')) {
      final uri = Uri.tryParse(raw);
      bookingId = uri?.queryParameters['id'] ?? '';
    } else if (raw.startsWith('BOOKING:')) {
      bookingId = raw.replaceFirst('BOOKING:', '').trim();
    }

    Booking? booking;
    if (bookingId.isNotEmpty) {
      booking = await ref.read(bookingServiceProvider).getBooking(bookingId);
    }

    final user = ref.read(currentAppUserProvider).value;
    final isTrainer = user?.role == UserRole.trainer;
    final validBooking = booking;

    if (!mounted) return;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1C1C1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              decoration: BoxDecoration(
                color: const Color(0xFF38383A),
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            const CircleAvatar(
              radius: 32,
              backgroundColor: Colors.white,
              child: Icon(Icons.confirmation_number_outlined, color: Colors.black, size: 34),
            ),
            const SizedBox(height: 16),
            const Text(
              'БИЛЕТ ПОДТВЕРЖДЁН',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white),
            ),
            const SizedBox(height: 6),
            if (booking != null) ...[
              Text(
                'Клиент: ${booking.clientName}\nТренировка: ${booking.priceItemName}\nВремя: ${booking.timeSlot}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, color: Colors.white, height: 1.4),
              ),
              const SizedBox(height: 8),
              Text(
                booking.isPaid ? 'ОПЛАЧЕНО ОНЛАЙН' : 'ОПЛАТА В КЛУБЕ',
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: booking.isPaid ? const Color(0xFF34D399) : Colors.amber,
                ),
              ),
            ] else ...[
              const Text(
                'Электронный билет на тренировку успешно прошёл валидацию.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Color(0xFF8E8E93)),
              ),
            ],
            const SizedBox(height: 24),
            if (isTrainer && validBooking != null && !validBooking.attended) ...[
              BrutalistButton(
                label: 'ОТМЕТИТЬ ВИЗИТ КЛИЕНТА',
                onPressed: () async {
                  final clientName = validBooking.clientName;
                  await ref.read(bookingServiceProvider).markAttendance(
                    bookingId: validBooking.id,
                    attended: true,
                  );
                  if (ctx.mounted) Navigator.pop(ctx);
                  if (mounted) {
                    BrutalistSnackbar.show(context, '✓ $clientName отмечен(а) на тренировке!', isSuccess: true);
                  }
                },
                isFullWidth: true,
              ),
              const SizedBox(height: 10),
            ],
            BrutalistButton(
              label: 'ОТЛИЧНО',
              onPressed: () {
                Navigator.pop(ctx);
                if (context.canPop()) {
                  context.pop();
                }
              },
              isSecondary: isTrainer && validBooking != null && !validBooking.attended,
              isFullWidth: true,
            ),
            const SizedBox(height: 10),
            BrutalistButton(
              label: 'СКАНИРОВАТЬ СЛЕДУЮЩИЙ',
              onPressed: () {
                Navigator.pop(ctx);
                setState(() => _scanned = false);
                _controller.start();
              },
              isSecondary: true,
              isFullWidth: true,
            ),
          ],
        ),
      ),
    );
  }

  void _onUrlScanned(String url) {
    setState(() => _scanned = true);
    _controller.stop();

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1C1C1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.link_rounded, color: Colors.white, size: 36),
            const SizedBox(height: 12),
            const Text(
              'НАЙДЕНА ССЫЛКА',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: const Color(0xFF2C2C2E),
                borderRadius: BorderRadius.circular(14),
              ),
              child: SelectableText(
                url,
                style: const TextStyle(color: Colors.white, fontSize: 13),
              ),
            ),
            const SizedBox(height: 20),
            BrutalistButton(
              label: 'СКОПИРОВАТЬ ССЫЛКУ',
              icon: Icons.copy_rounded,
              onPressed: () {
                Clipboard.setData(ClipboardData(text: url));
                BrutalistSnackbar.show(context, 'Ссылка скопирована!', isSuccess: true);
                Navigator.pop(ctx);
              },
              isFullWidth: true,
            ),
            const SizedBox(height: 10),
            BrutalistButton(
              label: 'СКАНИРОВАТЬ СНОВА',
              onPressed: () {
                Navigator.pop(ctx);
                setState(() => _scanned = false);
                _controller.start();
              },
              isSecondary: true,
              isFullWidth: true,
            ),
          ],
        ),
      ),
    );
  }

  void _onGenericTextScanned(String text) {
    setState(() => _scanned = true);
    _controller.stop();

    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1C1C1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.qr_code_2_rounded, color: Colors.white, size: 36),
            const SizedBox(height: 12),
            const Text(
              'ДАННЫЕ QR-КОДА',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: Colors.white),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              width: double.infinity,
              decoration: BoxDecoration(
                color: const Color(0xFF2C2C2E),
                borderRadius: BorderRadius.circular(16),
              ),
              child: SelectableText(
                text,
                style: const TextStyle(color: Colors.white, fontSize: 13, fontFamily: 'monospace'),
              ),
            ),
            const SizedBox(height: 20),
            BrutalistButton(
              label: 'СКОПИРОВАТЬ',
              icon: Icons.copy_rounded,
              onPressed: () {
                Clipboard.setData(ClipboardData(text: text));
                BrutalistSnackbar.show(context, 'Скопировано в буфер обмена!', isSuccess: true);
                Navigator.pop(ctx);
              },
              isFullWidth: true,
            ),
            const SizedBox(height: 10),
            BrutalistButton(
              label: 'СКАНИРОВАТЬ СНОВА',
              onPressed: () {
                Navigator.pop(ctx);
                setState(() => _scanned = false);
                _controller.start();
              },
              isSecondary: true,
              isFullWidth: true,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _scanFromGallery() async {
    try {
      final picker = ImagePicker();
      final file = await picker.pickImage(source: ImageSource.gallery);
      if (file == null) return;

      final capture = await _controller.analyzeImage(file.path);
      if (capture != null && capture.barcodes.isNotEmpty) {
        for (final barcode in capture.barcodes) {
          if (barcode.rawValue != null && barcode.rawValue!.trim().isNotEmpty) {
            _handleQrData(barcode.rawValue!.trim());
            return;
          }
        }
      }
      if (mounted) {
        BrutalistSnackbar.show(context, 'QR-код не найден на выбранном изображении', isError: true);
      }
    } catch (e) {
      if (mounted) {
        BrutalistSnackbar.show(context, 'Ошибка сканирования галереи: $e', isError: true);
      }
    }
  }

  void _scanTestQr() {
    final trainers = ref.read(trainersStreamProvider).value ?? TrainerService.fallbackTrainers;
    final trainerId = trainers.isNotEmpty ? trainers.first.uid : 'trainer_volkov';
    _handleQrData('trainbook://trainer/$trainerId');
  }

  void _showMyQrPassDialog() {
    final user = ref.read(currentAppUserProvider).value;
    final uid = user?.uid ?? 'guest_athlete';
    final name = user?.name ?? 'Спортсмен';
    final qrData = 'TRAINING_MEMBER:$uid:$name:${DateTime.now().millisecondsSinceEpoch}';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1C1C1E),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
        contentPadding: const EdgeInsets.all(24),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Icon(Icons.qr_code_rounded, color: Colors.black, size: 24),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        name,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 2),
                      const Text(
                        'ПЕРСОНАЛЬНЫЙ ПРОПУСК В ЗАЛ',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w500,
                          color: Color(0xFF8E8E93),
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
              ),
              child: QrImageView(
                data: qrData,
                version: QrVersions.auto,
                size: 200,
                backgroundColor: Colors.white,
                eyeStyle: const QrEyeStyle(
                  eyeShape: QrEyeShape.square,
                  color: Colors.black,
                ),
                dataModuleStyle: const QrDataModuleStyle(
                  dataModuleShape: QrDataModuleShape.square,
                  color: Colors.black,
                ),
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF2C2C2E),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.check_circle_rounded, color: Colors.white, size: 14),
                  SizedBox(width: 6),
                  Text(
                    'АКТИВЕН • ВХОД РАЗРЕШЁН',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            BrutalistButton(
              label: 'ЗАКРЫТЬ',
              onPressed: () => Navigator.pop(ctx),
              isFullWidth: true,
            ),
          ],
        ),
      ),
    );
  }

  void _openManualInputSheet() {
    final textCtrl = TextEditingController();
    final trainers = ref.read(trainersStreamProvider).value ?? TrainerService.fallbackTrainers;

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF1C1C1E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) => StatefulBuilder(
        builder: (context, setModalState) {
          final query = textCtrl.text.trim().toLowerCase();
          final filtered = trainers.where((t) {
            return t.name.toLowerCase().contains(query) ||
                t.uid.toLowerCase().contains(query) ||
                (t.specialization?.toLowerCase().contains(query) ?? false) ||
                (t.city?.toLowerCase().contains(query) ?? false);
          }).toList();

          return Padding(
            padding: EdgeInsets.only(
              bottom: MediaQuery.of(ctx).viewInsets.bottom + 24,
              left: 20,
              right: 20,
              top: 24,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 36,
                    height: 4,
                    decoration: BoxDecoration(
                      color: const Color(0xFF38383A),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 18),
                const Row(
                  children: [
                    Icon(Icons.person_search_rounded, color: Colors.white, size: 24),
                    SizedBox(width: 10),
                    Text(
                      'ВЫБОР ТРЕНЕРА ВРУЧНУЮ',
                      style: TextStyle(fontWeight: FontWeight.w800, fontSize: 17, color: Colors.white),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                const Text(
                  'Введите ID, ссылку или выберите тренера из списка ниже:',
                  style: TextStyle(fontSize: 13, color: Color(0xFF8E8E93)),
                ),
                const SizedBox(height: 16),
                TextField(
                  controller: textCtrl,
                  style: const TextStyle(color: Colors.white),
                  onChanged: (_) => setModalState(() {}),
                  decoration: InputDecoration(
                    hintText: 'Поиск по имени, городу или ID...',
                    hintStyle: const TextStyle(color: Color(0xFF8E8E93)),
                    filled: true,
                    fillColor: const Color(0xFF2C2C2E),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(18),
                      borderSide: BorderSide.none,
                    ),
                    suffixIcon: textCtrl.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.arrow_forward_rounded, color: Colors.white),
                            onPressed: () {
                              final id = textCtrl.text
                                  .trim()
                                  .replaceAll('trainbook://trainer/', '')
                                  .replaceAll('trainbook://checkin?trainer=', '');
                              if (id.isNotEmpty) {
                                Navigator.pop(ctx);
                                _onTrainerScanned(id);
                              }
                            },
                          )
                        : null,
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'ДОСТУПНЫЕ ТРЕНЕРЫ',
                  style: TextStyle(
                    letterSpacing: 0.8,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                    color: Color(0xFF8E8E93),
                  ),
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 240,
                  child: filtered.isEmpty
                      ? const Center(
                          child: Text(
                            'Тренеры не найдены',
                            style: TextStyle(color: Color(0xFF8E8E93), fontSize: 14),
                          ),
                        )
                      : ListView.separated(
                          itemCount: filtered.length,
                          separatorBuilder: (_, __) => const Divider(height: 1, color: Color(0xFF2C2C2E)),
                          itemBuilder: (context, idx) {
                            final t = filtered[idx];
                            return ListTile(
                              contentPadding: EdgeInsets.zero,
                              leading: CircleAvatar(
                                backgroundColor: const Color(0xFF2C2C2E),
                                child: Text(
                                  t.name.isNotEmpty ? t.name[0] : 'T',
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                                ),
                              ),
                              title: Text(
                                t.name,
                                style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 15, color: Colors.white),
                              ),
                              subtitle: Text(
                                t.specialization ?? t.city ?? 'Персональный тренер',
                                style: const TextStyle(fontSize: 13, color: Color(0xFF8E8E93)),
                              ),
                              trailing: const Icon(Icons.chevron_right_rounded, color: Color(0xFF8E8E93)),
                              onTap: () {
                                Navigator.pop(ctx);
                                _onTrainerScanned(t.uid);
                              },
                            );
                          },
                        ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    const frameSize = 250.0;
    final isPermitted = _hasPermission && _cameraErrorMessage == null;

    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: const Text('СКАНИРОВАНИЕ QR'),
        actions: [
          IconButton(
            icon: const Icon(Icons.qr_code_2_rounded, color: Colors.white),
            tooltip: 'Мой QR-пропуск',
            onPressed: _showMyQrPassDialog,
          ),
          if (isPermitted) ...[
            IconButton(
              icon: Icon(
                _isTorchOn ? Icons.flash_on_rounded : Icons.flash_off_rounded,
                color: _isTorchOn ? Colors.yellowAccent : const Color(0xFF8E8E93),
              ),
              tooltip: 'Вспышка',
              onPressed: () async {
                try {
                  await _controller.toggleTorch();
                  setState(() => _isTorchOn = !_isTorchOn);
                } catch (_) {
                  if (context.mounted) {
                    BrutalistSnackbar.show(context, 'Вспышка недоступна');
                  }
                }
              },
            ),
            IconButton(
              icon: const Icon(Icons.flip_camera_ios_rounded, color: Colors.white),
              tooltip: 'Сменить камеру',
              onPressed: () async {
                try {
                  await _controller.switchCamera();
                } catch (_) {
                  if (context.mounted) {
                    BrutalistSnackbar.show(context, 'Не удалось переключить камеру');
                  }
                }
              },
            ),
          ],
        ],
      ),
      body: Stack(
        alignment: Alignment.center,
        children: [
          // 1. Camera stream or permission / error UI
          if (isPermitted)
            MobileScanner(
              controller: _controller,
              onDetect: _onDetect,
              errorBuilder: (context, error) {
                return _buildErrorState(error.errorCode.name, error.errorDetails?.message);
              },
            )
          else if (_isCheckingPermission)
            const Center(
              child: CircularProgressIndicator(color: Colors.white),
            )
          else
            _buildPermissionPrompt(),

          // 2. Apple-style scan frame & Corner Accents
          if (isPermitted)
            Center(
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Container(
                    width: frameSize,
                    height: frameSize,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(28),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: 0.3),
                        width: 1.5,
                      ),
                    ),
                  ),
                  // White corner accents
                  SizedBox(
                    width: frameSize,
                    height: frameSize,
                    child: CustomPaint(
                      painter: _ScannerCornersPainter(color: Colors.white, cornerLength: 28, strokeWidth: 3.5),
                    ),
                  ),
                ],
              ),
            ),

          // 3. Bottom Controls & Action Bar
          Positioned(
            bottom: 32,
            left: 20,
            right: 20,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Instruction badge
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1C1C1E).withValues(alpha: 0.88),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: const Color(0xFF2C2C2E)),
                  ),
                  child: const Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.crop_free_rounded, color: Colors.white, size: 16),
                      SizedBox(width: 8),
                      Text(
                        'Наведите камеру на QR-код',
                        style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w600),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                // Apple Quick Action Pills
                Row(
                  children: [
                    Expanded(
                      child: BrutalistButton(
                        label: 'ИЗ ГАЛЕРЕИ',
                        icon: Icons.photo_library_outlined,
                        onPressed: _scanFromGallery,
                        isSecondary: true,
                        height: 48,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: BrutalistButton(
                        label: 'ТЕСТ QR',
                        icon: Icons.play_arrow_rounded,
                        onPressed: _scanTestQr,
                        isSecondary: true,
                        height: 48,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                BrutalistButton(
                  label: 'ВЫБРАТЬ ТРЕНЕРА ВРУЧНУЮ',
                  icon: Icons.search_rounded,
                  onPressed: _openManualInputSheet,
                  isOutlined: true,
                  isFullWidth: true,
                  height: 48,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionPrompt() {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: const BoxDecoration(
                color: Color(0xFF1C1C1E),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.camera_alt_outlined, size: 36, color: Colors.white),
            ),
            const SizedBox(height: 20),
            const Text(
              'ДОСТУП К КАМЕРЕ',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w700, color: Colors.white),
            ),
            const SizedBox(height: 10),
            Text(
              _isPermanentlyDenied
                  ? 'Камера заблокирована в настройках устройства. Чтобы сканировать QR-коды, нажмите кнопку ниже и выберите «Разрешить».'
                  : 'Для быстрого сканирования QR-кодов тренеров и билетов приложению необходим доступ к камере.\n\n💡 На смартфонах Samsung Galaxy (One UI): если разрешение дано, но камера не включается — откройте верхнюю шторку уведомлений и проверьте плитку «Доступ к камере».',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF8E8E93), fontSize: 13, height: 1.45),
            ),
            const SizedBox(height: 24),
            BrutalistButton(
              label: _isPermanentlyDenied ? 'ОТКРЫТЬ НАСТРОЙКИ СИСТЕМЫ' : 'РАЗРЕШИТЬ КАМЕРУ',
              icon: _isPermanentlyDenied ? Icons.settings_rounded : Icons.camera_alt_rounded,
              onPressed: _isPermanentlyDenied ? openAppSettings : _requestPermission,
              isFullWidth: true,
            ),
            const SizedBox(height: 10),
            if (!_isPermanentlyDenied)
              const BrutalistButton(
                label: 'НАСТРОЙКИ ANDROID',
                icon: Icons.settings_rounded,
                onPressed: openAppSettings,
                isSecondary: true,
                isFullWidth: true,
              ),
            if (!_isPermanentlyDenied) const SizedBox(height: 10),
            BrutalistButton(
              label: 'ВЫБРАТЬ QR ИЗ ГАЛЕРЕИ',
              icon: Icons.photo_library_outlined,
              onPressed: _scanFromGallery,
              isSecondary: true,
              isFullWidth: true,
            ),
            const SizedBox(height: 10),
            BrutalistButton(
              label: 'ВЫБРАТЬ ТРЕНЕРА ВРУЧНУЮ',
              icon: Icons.search_rounded,
              onPressed: _openManualInputSheet,
              isOutlined: true,
              isFullWidth: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(String errorCode, String? details) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 64,
              height: 64,
              decoration: const BoxDecoration(
                color: Color(0xFF1C1C1E),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.videocam_off_outlined, size: 32, color: Color(0xFF8E8E93)),
            ),
            const SizedBox(height: 16),
            const Text(
              'КАМЕРА НЕДОСТУПНА',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: Colors.white),
            ),
            const SizedBox(height: 8),
            Text(
              details != null && details.isNotEmpty
                  ? 'Код ошибки: $errorCode\n$details'
                  : 'Не удалось инициализировать видеопоток камеры ($errorCode).\n\n💡 На смартфонах Samsung (One UI) проверьте шторку быстрых настроек: переключатель «Доступ к камере» должен быть включён.',
              textAlign: TextAlign.center,
              style: const TextStyle(color: Color(0xFF8E8E93), fontSize: 13, height: 1.4),
            ),
            const SizedBox(height: 24),
            Row(
              children: [
                Expanded(
                  child: BrutalistButton(
                    label: 'ПОВТОРИТЬ',
                    icon: Icons.refresh_rounded,
                    onPressed: _retryCamera,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: BrutalistButton(
                    label: 'ГАЛЕРЕЯ',
                    icon: Icons.photo_library_rounded,
                    onPressed: _scanFromGallery,
                    isSecondary: true,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const BrutalistButton(
              label: 'НАСТРОЙКИ СИСТЕМЫ',
              icon: Icons.settings_rounded,
              onPressed: openAppSettings,
              isSecondary: true,
              isFullWidth: true,
            ),
            const SizedBox(height: 10),
            BrutalistButton(
              label: 'ВЫБРАТЬ ТРЕНЕРА ИЗ СПИСКА',
              icon: Icons.person_search_rounded,
              onPressed: _openManualInputSheet,
              isOutlined: true,
              isFullWidth: true,
            ),
          ],
        ),
      ),
    );
  }
}

class _ScannerCornersPainter extends CustomPainter {
  final Color color;
  final double cornerLength;
  final double strokeWidth;

  _ScannerCornersPainter({
    required this.color,
    required this.cornerLength,
    required this.strokeWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final w = size.width;
    final h = size.height;
    const r = 24.0;

    // Top Left Corner
    final pathTL = Path()
      ..moveTo(0, cornerLength)
      ..lineTo(0, r)
      ..arcToPoint(const Offset(r, 0), radius: const Radius.circular(r))
      ..lineTo(cornerLength, 0);
    canvas.drawPath(pathTL, paint);

    // Top Right Corner
    final pathTR = Path()
      ..moveTo(w - cornerLength, 0)
      ..lineTo(w - r, 0)
      ..arcToPoint(Offset(w, r), radius: const Radius.circular(r))
      ..lineTo(w, cornerLength);
    canvas.drawPath(pathTR, paint);

    // Bottom Right Corner
    final pathBR = Path()
      ..moveTo(w, h - cornerLength)
      ..lineTo(w, h - r)
      ..arcToPoint(Offset(w - r, h), radius: const Radius.circular(r))
      ..lineTo(w - cornerLength, h);
    canvas.drawPath(pathBR, paint);

    // Bottom Left Corner
    final pathBL = Path()
      ..moveTo(cornerLength, h)
      ..lineTo(r, h)
      ..arcToPoint(Offset(0, h - r), radius: const Radius.circular(r))
      ..lineTo(0, h - cornerLength);
    canvas.drawPath(pathBL, paint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
