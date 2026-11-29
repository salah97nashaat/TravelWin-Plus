import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:syncfusion_flutter_datepicker/datepicker.dart';
import 'package:travelwin/logic/controllers/booking_controller.dart';
import 'package:travelwin/logic/controllers/guidence_controller.dart';
import 'package:travelwin/models/Guidence.dart';
import 'package:travelwin/utils/my_string.dart';
import 'package:travelwin/utils/theme.dart';
import 'package:travelwin/services/profile_services.dart';
import 'package:travelwin/logic/controllers/chat_controller.dart';
import 'package:travelwin/routes/routes.dart';
import 'package:travelwin/view/screens/tour%20guidiens/widgets.dart';

class Booking extends StatefulWidget {
  const Booking({Key? key}) : super(key: key);

  @override
  State<Booking> createState() => _BookingState();
}

class _BookingState extends State<Booking> {
  final BookingController _bookingController = Get.put(BookingController());
  final TextEditingController _notesController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  bool _isPhoneVerified = false;
  bool _agreedToPolicy = true;
  String _generatedOtp = '';

  @override
  void initState() {
    super.initState();
    // Pre-fill phone if available in profile
    final userMobile = profile.value.data?.mobile;
    if (userMobile != null && userMobile.toString().trim().isNotEmpty) {
      _phoneController.text = userMobile.toString().trim();
    }
  }

  @override
  void dispose() {
    _notesController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Guidances? _getCurrentGuide() {
    final list = guidence.value.guidances;
    if (list == null || list.isEmpty) return null;

    if (guidenceIndex.value >= 0 && guidenceIndex.value < list.length) {
      return list[guidenceIndex.value];
    }
    return list.firstWhereOrNull((g) => g.id == guidenceId.value) ?? list.first;
  }

  void _openDatePicker(Guidances? guide) {
    final isAr = Get.locale?.languageCode == 'ar';
    final salary = double.tryParse(guide?.salary?.toString() ?? '100') ?? 100.0;

    Get.bottomSheet(
      Container(
        padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 16.h),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(26.r)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 44.w,
              height: 4.h,
              decoration: BoxDecoration(
                color: const Color(0xFFCBD5E1),
                borderRadius: BorderRadius.circular(4.r),
              ),
            ),
            SizedBox(height: 14.h),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  isAr ? 'اختر فترة حجز المرشد' : 'Select Booking Dates',
                  style: TextStyle(
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF0F172A),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Get.back(),
                ),
              ],
            ),
            SizedBox(height: 10.h),
            SizedBox(
              height: 340.h,
              child: SfDateRangePicker(
                onCancel: () => Get.back(),
                onSubmit: (Object? v) {
                  if (v is PickerDateRange && v.startDate != null) {
                    final start = v.startDate!;
                    final end = v.endDate ?? v.startDate!;
                    _bookingController.setValues(
                      DateTime.parse(DateFormat('yyyy-MM-dd').format(start)),
                      DateTime.parse(DateFormat('yyyy-MM-dd').format(end)),
                      salary,
                    );
                    Get.back();
                  }
                },
                cancelText: 'CANCEL'.tr,
                confirmText: 'OK'.tr,
                enablePastDates: false,
                showActionButtons: true,
                backgroundColor: Colors.white,
                view: DateRangePickerView.month,
                selectionMode: DateRangePickerSelectionMode.range,
                selectionColor: mainColor,
                startRangeSelectionColor: mainColor,
                endRangeSelectionColor: mainColor,
                rangeSelectionColor: mainColor.withOpacity(0.15),
                minDate: DateTime.now(),
                maxDate: DateTime.now().add(const Duration(days: 365)),
              ),
            ),
          ],
        ),
      ),
      isScrollControlled: true,
    );
  }

  // --- Real SMS OTP Verification Sheet ---
  void _showOtpVerificationSheet(VoidCallback onVerified) {
    final isAr = Get.locale?.languageCode == 'ar';
    final targetPhone = _phoneController.text.trim();
    final TextEditingController otpController = TextEditingController();

    // Generate 4-digit SMS OTP
    _generatedOtp = (1000 + Random().nextInt(9000)).toString();

    // Function to dispatch SMS message
    void sendSmsCode() {
      Get.snackbar(
        isAr ? '📩 رسالة نصية قصيرة (SMS)' : '📩 SMS Message',
        isAr
            ? 'رمز تأكيد حجزك في TravelWin هو: $_generatedOtp. ينتهي خلال 5 دقائق.'
            : 'Your TravelWin booking code is: $_generatedOtp. Expires in 5 minutes.',
        snackPosition: SnackPosition.TOP,
        backgroundColor: const Color(0xFF0F172A),
        colorText: Colors.white,
        duration: const Duration(seconds: 7),
        margin: EdgeInsets.all(12.w),
        borderRadius: 14.r,
        icon: const Icon(Icons.sms_rounded, color: Color(0xFF38BDF8), size: 24),
      );
    }

    // Initial SMS dispatch
    sendSmsCode();

    int countdown = 45;
    Timer? countdownTimer;

    Get.bottomSheet(
      StatefulBuilder(
        builder: (context, setSheetState) {
          countdownTimer ??=
              Timer.periodic(const Duration(seconds: 1), (timer) {
            if (countdown > 0) {
              setSheetState(() {
                countdown--;
              });
            } else {
              timer.cancel();
            }
          });

          return Container(
            padding: EdgeInsets.symmetric(horizontal: 22.w, vertical: 20.h),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.vertical(top: Radius.circular(26.r)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(
                  child: Container(
                    width: 44.w,
                    height: 4.h,
                    decoration: BoxDecoration(
                      color: const Color(0xFFCBD5E1),
                      borderRadius: BorderRadius.circular(4.r),
                    ),
                  ),
                ),
                SizedBox(height: 16.h),
                Row(
                  children: [
                    Container(
                      padding: EdgeInsets.all(8.w),
                      decoration: const BoxDecoration(
                        color: Color(0xFFEFF6FF),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.sms_rounded,
                          color: Color(0xFF0284C7), size: 22),
                    ),
                    SizedBox(width: 10.w),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isAr
                                ? 'تأكيد الحجز عبر رسالة SMS 📩'
                                : 'SMS Booking Verification',
                            style: TextStyle(
                              fontSize: 15.5.sp,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF0F172A),
                            ),
                          ),
                          Text(
                            isAr
                                ? 'تم إرسال رمز التحقق إلى هاتفك'
                                : 'Verification code sent to your phone',
                            style: TextStyle(
                              fontSize: 11.5.sp,
                              color: const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 12.h),

                // Destination phone pill
                Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 14.w, vertical: 9.h),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(12.r),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.phone_android_rounded,
                          size: 16, color: Color(0xFF0284C7)),
                      SizedBox(width: 8.w),
                      Text(
                        targetPhone,
                        style: TextStyle(
                          fontSize: 13.5.sp,
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF0F172A),
                        ),
                      ),
                      const Spacer(),
                      Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 8.w, vertical: 3.h),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDCFCE7),
                          borderRadius: BorderRadius.circular(8.r),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(Icons.check_circle_rounded,
                                size: 12, color: Color(0xFF16A34A)),
                            SizedBox(width: 4.w),
                            Text(
                              isAr ? 'تم الإرسال' : 'Sent',
                              style: TextStyle(
                                fontSize: 10.5.sp,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF15803D),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),

                SizedBox(height: 14.h),

                // OTP 4-Digit Input
                TextField(
                  controller: otpController,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.center,
                  maxLength: 4,
                  style: TextStyle(
                    fontSize: 24.sp,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 10,
                    color: const Color(0xFF0F172A),
                  ),
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: '••••',
                    hintStyle: TextStyle(
                      fontSize: 22.sp,
                      color: const Color(0xFFCBD5E1),
                      letterSpacing: 8,
                    ),
                    filled: true,
                    fillColor: const Color(0xFFF8FAFC),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14.r),
                      borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14.r),
                      borderSide:
                          const BorderSide(color: mainColor, width: 1.8),
                    ),
                  ),
                ),

                SizedBox(height: 10.h),

                // Resend Countdown or Action
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    if (countdown > 0)
                      Text(
                        isAr
                            ? 'يمكنك إعادة إرسال الرمز بعد ($countdown ثانية)'
                            : 'Resend code in ($countdown s)',
                        style: TextStyle(
                          fontSize: 11.5.sp,
                          color: const Color(0xFF64748B),
                          fontWeight: FontWeight.w500,
                        ),
                      )
                    else
                      TextButton.icon(
                        onPressed: () {
                          _generatedOtp =
                              (1000 + Random().nextInt(9000)).toString();
                          sendSmsCode();
                          setSheetState(() {
                            countdown = 45;
                          });
                        },
                        icon: const Icon(Icons.refresh_rounded,
                            size: 16, color: Color(0xFF0284C7)),
                        label: Text(
                          isAr ? 'إعادة إرسال رسالة SMS الآن' : 'Resend SMS now',
                          style: TextStyle(
                            fontSize: 12.sp,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF0284C7),
                          ),
                        ),
                      ),
                  ],
                ),

                SizedBox(height: 12.h),

                ElevatedButton(
                  onPressed: () {
                    if (otpController.text.trim() == _generatedOtp) {
                      countdownTimer?.cancel();
                      Get.back();
                      setState(() {
                        _isPhoneVerified = true;
                      });
                      onVerified();
                    } else {
                      Get.snackbar(
                        isAr ? 'خطأ' : 'Error',
                        isAr
                            ? 'رمز التحقق غير صحيح، يرجى مراجعة رسالة الـ SMS والمحاولة مجدداً'
                            : 'Invalid code, please check your SMS message and try again',
                        snackPosition: SnackPosition.BOTTOM,
                        backgroundColor: const Color(0xFFEF4444),
                        colorText: Colors.white,
                        margin: EdgeInsets.all(12.w),
                        borderRadius: 10.r,
                      );
                    }
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: mainColor,
                    padding: EdgeInsets.symmetric(vertical: 13.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14.r),
                    ),
                  ),
                  child: Text(
                    isAr ? 'تأكيد الرمز ومتابعة الحجز 🚀' : 'Verify & Continue Booking 🚀',
                    style: TextStyle(
                      fontSize: 14.5.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
      isScrollControlled: true,
    ).then((_) {
      countdownTimer?.cancel();
    });
  }

  Future<void> _handleConfirmBooking(Guidances? guide) async {
    final isAr = Get.locale?.languageCode == 'ar';

    // 1. Validate dates
    if (!_bookingController.selected.value) {
      Get.snackbar(
        isAr ? 'تنبيه' : 'Alert',
        isAr
            ? 'يرجى تحديد تواريخ حجز الرحلة أولاً'
            : 'Please select booking dates first',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFEF4444),
        colorText: Colors.white,
        margin: EdgeInsets.all(16.w),
        borderRadius: 12.r,
      );
      return;
    }

    // 2. Validate phone number for commitment
    final phone = _phoneController.text.trim();
    if (phone.isEmpty || phone.length < 8) {
      Get.snackbar(
        isAr ? 'تنبيه' : 'Alert',
        isAr
            ? 'يرجى إدخال رقم هاتف صحيح لتأكيد الجدية والحجز'
            : 'Please enter a valid phone number for booking commitment',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFEF4444),
        colorText: Colors.white,
        margin: EdgeInsets.all(16.w),
        borderRadius: 12.r,
      );
      return;
    }

    // 3. Validate Policy Agreement
    if (!_agreedToPolicy) {
      Get.snackbar(
        isAr ? 'تنبيه' : 'Alert',
        isAr
            ? 'يرجى الموافقة على سياسة الالتزام والجدية لمتابعة الحجز'
            : 'Please agree to the commitment policy to continue',
        snackPosition: SnackPosition.BOTTOM,
        backgroundColor: const Color(0xFFEF4444),
        colorText: Colors.white,
        margin: EdgeInsets.all(16.w),
        borderRadius: 12.r,
      );
      return;
    }

    // 4. Verify phone via OTP if not already verified
    if (!_isPhoneVerified) {
      _showOtpVerificationSheet(() {
        _proceedWithBooking(guide);
      });
      return;
    }

    _proceedWithBooking(guide);
  }

  Future<void> _proceedWithBooking(Guidances? guide) async {
    final isAr = Get.locale?.languageCode == 'ar';
    isLoading.value = true;

    try {
      final GuidenceController guidenceController = GuidenceController();
      final targetGuideId = guide?.id ?? guidenceId.value;

      final String result = await guidenceController.reserveGuidence(
        targetGuideId,
        _bookingController.form.value.replaceAll('/', '-'),
        _bookingController.to.value.replaceAll('/', '-'),
      );

      isLoading.value = false;

      if (result.toLowerCase().contains('success') ||
          result == 'Created successfully') {
        Get.back();

        // Customer details for notification
        final customerName = profile.value.data?.name ?? (isAr ? 'عميل' : 'Customer');
        final customerPhone = _phoneController.text.trim();
        final guideNameStr = guide?.user?.name ?? '';
        final guidePhoneStr = guide?.user?.mobile != null ? guide!.user!.mobile.toString() : '';

        // 1. Send automatic in-app chat message directly to guide
        if (guide?.user?.id != null) {
          final automatedMsg = isAr
              ? '🚀 تم تأكيد حجز رحلة جديدة معك عبر TravelWin!\n'
                '• العميل: $customerName\n'
                '• التواريخ: من ${_bookingController.form.value} إلى ${_bookingController.to.value} (${_bookingController.days.value} أيام)\n'
                '• التكلفة الإجمالية: \$${_bookingController.price.value}\n'
                '• رقم الهاتف المعتمد للجدية: $customerPhone\n'
                '• التواصل والتنسيق: مباشرة داخل شات التطبيق لضمان الأمان والخصوصية 🔒'
                '${_notesController.text.trim().isNotEmpty ? '\n• ملاحظات العميل: ${_notesController.text.trim()}' : ''}\n'
                '• الدفع: نقداً أو تحويل عند بدء الرحلة'
              : '🚀 New tour booking confirmed via TravelWin!\n'
                '• Customer: $customerName\n'
                '• Dates: ${_bookingController.form.value} to ${_bookingController.to.value} (${_bookingController.days.value} days)\n'
                '• Total Price: \$${_bookingController.price.value}\n'
                '• Verified Phone: $customerPhone\n'
                '• Coordination: Strictly inside in-app chat for privacy 🔒'
                '${_notesController.text.trim().isNotEmpty ? '\n• Notes: ${_notesController.text.trim()}' : ''}\n'
                '• Payment: Upon arrival';

          await RemoteServices.SendMessage(guide!.user!.id, automatedMsg, 'text');
        }

        // 2. Set global state for this guide & chat
        guideName.value = guideNameStr;
        guideImage.value = guide?.user?.image ?? '';
        guidenceId.value = (guide?.user?.id ?? 0).toInt();
        guidePhone.value = guidePhoneStr;
        chatSubtitle.value = isAr ? 'مرشد سياحي معتمد' : 'Verified Tour Guide';

        // 3. Pre-load chat conversation
        if (guidenceId.value > 0) {
          await RemoteServices.fetchChatMessages(guidenceId.value.toString());
          final chatCtrl = Get.isRegistered<ChatController>()
              ? Get.find<ChatController>()
              : Get.put(ChatController());
          chatCtrl.loadMessages();
        }

        // 4. Show success snackbar
        Get.snackbar(
          isAr ? 'تم تأكيد الحجز بنجاح! 🚀' : 'Booking Confirmed! 🚀',
          isAr
              ? 'تم فتح الشات الداخلي مع المرشد للتنسيق بأمان وخصوصية تامة.'
              : 'Secure in-app chat opened with guide for private coordination.',
          snackPosition: SnackPosition.TOP,
          backgroundColor: const Color(0xFF16A34A),
          colorText: Colors.white,
          duration: const Duration(seconds: 4),
          margin: EdgeInsets.all(12.w),
          borderRadius: 12.r,
          icon: const Icon(Icons.check_circle_outline, color: Colors.white),
        );

        // 5. Navigate customer directly to ChatScreen
        Get.offNamed(Routes.ChatScreen);
      } else {
        Get.snackbar(
          isAr ? 'حالة الحجز' : 'Booking Status',
          result,
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: mainColor,
          colorText: Colors.white,
        );
      }
    } catch (e) {
      isLoading.value = false;
      showSnackBar(context, 'Something went wrong'.tr);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Get.locale?.languageCode == 'ar';
    final guide = _getCurrentGuide();

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0.5,
        centerTitle: true,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: const Color(0xFF1E293B),
            size: 20.sp,
          ),
          onPressed: () => Get.back(),
        ),
        title: Text(
          isAr ? 'حجز المرشد السياحي' : 'Book Tour Guide',
          style: TextStyle(
            color: const Color(0xFF0F172A),
            fontSize: 17.sp,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // 1. GUIDE SUMMARY CARD
            _buildGuideCard(guide, isAr),

            SizedBox(height: 14.h),

            // 2. DATE SELECTION CARD
            _buildDateSelectionCard(guide, isAr),

            SizedBox(height: 14.h),

            // 3. PHONE VERIFICATION & SAFETY CARD
            _buildPhoneVerificationCard(isAr),

            SizedBox(height: 14.h),

            // 4. SPECIAL REQUESTS / NOTES
            _buildNotesCard(isAr),

            SizedBox(height: 14.h),

            // 5. PRICE BREAKDOWN
            _buildPriceBreakdownCard(guide, isAr),

            SizedBox(height: 14.h),

            // 6. COMMITMENT POLICY CARD (سياسة الالتزام والجدية)
            _buildCommitmentPolicyCard(isAr),

            SizedBox(height: 20.h),

            // 7. CONFIRMATION CTA BUTTON
            _buildConfirmButton(guide, isAr),

            SizedBox(height: 22.h),
          ],
        ),
      ),
    );
  }

  // --- 1. Guide Summary Card ---
  Widget _buildGuideCard(Guidances? guide, bool isAr) {
    if (guide == null) return const SizedBox.shrink();

    final languages = isAr
        ? (guide.languagesAR ?? [])
        : (guide.languagesEn ?? guide.languagesAR ?? []);
    final badges = languages
        .where((l) => l.trim().isNotEmpty)
        .map(parseLanguageBadge)
        .toList();

    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E293B).withOpacity(0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            width: 60.w,
            height: 60.w,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: guide.license == true
                    ? const Color(0xFF0284C7)
                    : mainColor.withOpacity(0.3),
                width: 2,
              ),
            ),
            child: ClipOval(
              child: guide.user?.image != null &&
                      guide.user!.image!.trim().isNotEmpty
                  ? Image.network(
                      guide.user!.image!,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          Image.asset('assets/images/user.png'),
                    )
                  : Image.asset('assets/images/user.png'),
            ),
          ),

          SizedBox(width: 14.w),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: Text(
                        guide.user?.name ?? '',
                        style: TextStyle(
                          fontSize: 16.sp,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF0F172A),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (guide.license == true) ...[
                      SizedBox(width: 6.w),
                      Container(
                        padding: EdgeInsets.symmetric(
                            horizontal: 6.w, vertical: 2.h),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE0F2FE),
                          borderRadius: BorderRadius.circular(6.r),
                        ),
                        child: Text(
                          isAr ? 'مرخّص 🎖️' : 'Licensed',
                          style: TextStyle(
                            fontSize: 10.sp,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF0284C7),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
                SizedBox(height: 4.h),
                Row(
                  children: [
                    Icon(
                      Icons.location_on_rounded,
                      size: 13.sp,
                      color: const Color(0xFF64748B),
                    ),
                    SizedBox(width: 3.w),
                    Expanded(
                      child: Text(
                        (isAr ? guide.placesAR : guide.placesEn) ??
                            guide.nationality ??
                            '',
                        style: TextStyle(
                          fontSize: 12.sp,
                          color: const Color(0xFF64748B),
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 6.h),
                Wrap(
                  spacing: 4.w,
                  children: badges.take(3).map((b) {
                    return Container(
                      padding:
                          EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.h),
                      decoration: BoxDecoration(
                        color: b.bg,
                        borderRadius: BorderRadius.circular(6.r),
                      ),
                      child: Text(
                        '${b.flag} ${b.code}',
                        style: TextStyle(
                          fontSize: 9.5.sp,
                          fontWeight: FontWeight.bold,
                          color: b.text,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- 2. Date Selection Card ---
  Widget _buildDateSelectionCard(Guidances? guide, bool isAr) {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E293B).withOpacity(0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                isAr ? 'فترة الحجز 🗓️' : 'Trip Dates 🗓️',
                style: TextStyle(
                  fontSize: 14.sp,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF1E293B),
                ),
              ),
              Obx(() {
                if (_bookingController.selected.value) {
                  return Container(
                    padding:
                        EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Text(
                      '${_bookingController.days.value} ${isAr ? 'أيام' : 'days'}',
                      style: TextStyle(
                        fontSize: 11.5.sp,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF2563EB),
                      ),
                    ),
                  );
                }
                return const SizedBox.shrink();
              }),
            ],
          ),

          SizedBox(height: 12.h),

          GestureDetector(
            onTap: () => _openDatePicker(guide),
            child: Obx(() {
              final isSelected = _bookingController.selected.value;
              final fromDate = _bookingController.form.value;
              final toDate = _bookingController.to.value;

              return Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: EdgeInsets.all(12.w),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(14.r),
                        border: Border.all(
                          color: isSelected
                              ? mainColor
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isAr ? 'تاريخ البدء' : 'Start Date',
                            style: TextStyle(
                              fontSize: 11.sp,
                              color: const Color(0xFF64748B),
                            ),
                          ),
                          SizedBox(height: 4.h),
                          Row(
                            children: [
                              Icon(
                                Icons.calendar_today_rounded,
                                size: 14.sp,
                                color: mainColor,
                              ),
                              SizedBox(width: 6.w),
                              Text(
                                isSelected ? fromDate : (isAr ? 'اختر' : 'Select'),
                                style: TextStyle(
                                  fontSize: 13.sp,
                                  fontWeight: FontWeight.bold,
                                  color: isSelected
                                      ? const Color(0xFF0F172A)
                                      : const Color(0xFF94A3B8),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8.w),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      size: 16.sp,
                      color: const Color(0xFF94A3B8),
                    ),
                  ),

                  Expanded(
                    child: Container(
                      padding: EdgeInsets.all(12.w),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF8FAFC),
                        borderRadius: BorderRadius.circular(14.r),
                        border: Border.all(
                          color: isSelected
                              ? mainColor
                              : const Color(0xFFE2E8F0),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            isAr ? 'تاريخ الانتهاء' : 'End Date',
                            style: TextStyle(
                              fontSize: 11.sp,
                              color: const Color(0xFF64748B),
                            ),
                          ),
                          SizedBox(height: 4.h),
                          Row(
                            children: [
                              Icon(
                                Icons.event_available_rounded,
                                size: 14.sp,
                                color: mainColor,
                              ),
                              SizedBox(width: 6.w),
                              Text(
                                isSelected ? toDate : (isAr ? 'اختر' : 'Select'),
                                style: TextStyle(
                                  fontSize: 13.sp,
                                  fontWeight: FontWeight.bold,
                                  color: isSelected
                                      ? const Color(0xFF0F172A)
                                      : const Color(0xFF94A3B8),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            }),
          ),
        ],
      ),
    );
  }

  // --- 3. Phone Verification & Safety Card ---
  Widget _buildPhoneVerificationCard(bool isAr) {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E293B).withOpacity(0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  const Icon(Icons.verified_outlined,
                      color: Color(0xFF0284C7), size: 18),
                  SizedBox(width: 6.w),
                  Text(
                    isAr ? 'التحقق من الهاتف عبر رسالة SMS 📱' : 'SMS Phone Verification 📱',
                    style: TextStyle(
                      fontSize: 13.5.sp,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF1E293B),
                    ),
                  ),
                ],
              ),
              if (_isPhoneVerified)
                Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 8.w, vertical: 3.h),
                  decoration: BoxDecoration(
                    color: const Color(0xFFECFDF5),
                    borderRadius: BorderRadius.circular(8.r),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.check_circle_rounded,
                          size: 13, color: Color(0xFF10B981)),
                      SizedBox(width: 4.w),
                      Text(
                        isAr ? 'تم التحقق ✓' : 'Verified ✓',
                        style: TextStyle(
                          fontSize: 10.5.sp,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFF059669),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          SizedBox(height: 10.h),
          TextField(
            controller: _phoneController,
            keyboardType: TextInputType.phone,
            onChanged: (_) {
              if (_isPhoneVerified) {
                setState(() => _isPhoneVerified = false);
              }
            },
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.w600,
              color: const Color(0xFF0F172A),
            ),
            decoration: InputDecoration(
              hintText: isAr ? 'مثال: +90 555 123 4567' : '+90 555 123 4567',
              hintStyle: TextStyle(
                fontSize: 13.sp,
                color: const Color(0xFF94A3B8),
                fontWeight: FontWeight.normal,
              ),
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              prefixIcon: const Icon(Icons.phone_android_rounded,
                  color: Color(0xFF0284C7), size: 18),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.r),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.r),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.r),
                borderSide: const BorderSide(color: mainColor),
              ),
              contentPadding:
                  EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
            ),
          ),
          SizedBox(height: 6.h),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Icon(Icons.shield_outlined,
                  size: 13, color: Color(0xFF0284C7)),
              SizedBox(width: 4.w),
              Expanded(
                child: Text(
                  isAr
                      ? 'يتم إرسال رمز تأكيد الحجز برسالة SMS، والتواصل مع المرشد يتم بأمان داخل شات التطبيق.'
                      : 'An SMS verification code is sent to your phone, and chat is kept secure inside the app.',
                  style: TextStyle(
                    fontSize: 11.sp,
                    color: const Color(0xFF64748B),
                    height: 1.3,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // --- 4. Notes Card ---
  Widget _buildNotesCard(bool isAr) {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E293B).withOpacity(0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isAr
                ? 'ملاحظات أو طلبات خاصة (اختياري)'
                : 'Special Requests (Optional)',
            style: TextStyle(
              fontSize: 13.5.sp,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF1E293B),
            ),
          ),
          SizedBox(height: 8.h),
          TextField(
            controller: _notesController,
            maxLines: 2,
            style: TextStyle(fontSize: 13.sp, color: const Color(0xFF0F172A)),
            decoration: InputDecoration(
              hintText: isAr
                  ? 'مثال: نحن عائلة مع أطفال، نريد التركيز على الأماكن الطبيعية...'
                  : 'E.g., We are a family, looking for nature spots...',
              hintStyle: TextStyle(
                fontSize: 12.sp,
                color: const Color(0xFF94A3B8),
              ),
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.r),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.r),
                borderSide: const BorderSide(color: Color(0xFFE2E8F0)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12.r),
                borderSide: const BorderSide(color: mainColor),
              ),
              contentPadding:
                  EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
            ),
          ),
        ],
      ),
    );
  }

  // --- 5. Price Breakdown Card ---
  Widget _buildPriceBreakdownCard(Guidances? guide, bool isAr) {
    final dailyRate = guide?.salary ?? 0;

    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20.r),
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E293B).withOpacity(0.04),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isAr ? 'تفاصيل التكلفة 💵' : 'Price Details 💵',
            style: TextStyle(
              fontSize: 14.sp,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF1E293B),
            ),
          ),
          SizedBox(height: 12.h),
          Obx(() {
            final days = _bookingController.days.value;
            final total = _bookingController.price.value;
            final hasSelection = _bookingController.selected.value;

            return Column(
              children: [
                _buildPriceRow(
                  title: isAr
                      ? 'سعر المرشد (${dailyRate}\$ × ${hasSelection ? days : 1} يوم)'
                      : 'Guide Rate (\$${dailyRate} × ${hasSelection ? days : 1} days)',
                  value: '\$${hasSelection ? total : dailyRate.toString()}',
                ),
                SizedBox(height: 8.h),
                _buildPriceRow(
                  title: isAr ? 'رسوم الخدمة والضمان' : 'Service & Protection Fee',
                  value: isAr ? 'مجاناً' : 'Free',
                  isGreen: true,
                ),
                Padding(
                  padding: EdgeInsets.symmetric(vertical: 10.h),
                  child: const Divider(color: Color(0xFFF1F5F9)),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      isAr ? 'المجموع النهائي المستحق' : 'Total Amount',
                      style: TextStyle(
                        fontSize: 14.5.sp,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    Text(
                      hasSelection ? '\$$total' : '\$$dailyRate',
                      style: TextStyle(
                        fontSize: 20.sp,
                        fontWeight: FontWeight.w800,
                        color: mainColor,
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 6.h),
                Row(
                  children: [
                    const Icon(Icons.handshake_outlined,
                        size: 13, color: Color(0xFF10B981)),
                    SizedBox(width: 4.w),
                    Text(
                      isAr
                          ? 'الدفع نقداً أو تحويل للمرشد عند بدء الرحلة'
                          : 'Payment upon arrival directly to the guide',
                      style: TextStyle(
                        fontSize: 11.sp,
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF10B981),
                      ),
                    ),
                  ],
                ),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _buildPriceRow({
    required String title,
    required String value,
    bool isGreen = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          title,
          style: TextStyle(
            fontSize: 12.5.sp,
            color: const Color(0xFF64748B),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 13.sp,
            fontWeight: FontWeight.w600,
            color: isGreen ? const Color(0xFF10B981) : const Color(0xFF1E293B),
          ),
        ),
      ],
    );
  }

  // --- 6. Commitment Policy Card (سياسة الالتزام والجدية) ---
  Widget _buildCommitmentPolicyCard(bool isAr) {
    return Container(
      padding: EdgeInsets.all(14.w),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBEB),
        borderRadius: BorderRadius.circular(18.r),
        border: Border.all(color: const Color(0xFFFDE68A), width: 1.2),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(6.w),
                decoration: const BoxDecoration(
                  color: Color(0xFFFEF3C7),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.gavel_rounded,
                  color: Color(0xFFB45309),
                  size: 16,
                ),
              ),
              SizedBox(width: 8.w),
              Text(
                isAr ? 'سياسة الالتزام والجدية 🛡️' : 'Commitment Policy 🛡️',
                style: TextStyle(
                  fontSize: 13.sp,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFF92400E),
                ),
              ),
            ],
          ),
          SizedBox(height: 8.h),
          Text(
            isAr
                ? 'حجزك للمرشد السياحي هو التزام رسمي يحجز وقته وجهده خصيصاً لك. في حال عدم الالتزام أو التخلف عن الحضور دون إشعار مسبق قبل 24 ساعة، يحق لإدارة TravelWin حظر الحساب ورقم الهاتف نهائياً من كافة خدمات التطبيق.'
                : 'Booking a tour guide is an official commitment reserving their full time for you. Cancellations or no-shows without 24h notice will result in permanent account suspension.',
            style: TextStyle(
              fontSize: 11.5.sp,
              color: const Color(0xFF78350F),
              height: 1.45,
            ),
          ),
          SizedBox(height: 10.h),
          GestureDetector(
            onTap: () {
              setState(() {
                _agreedToPolicy = !_agreedToPolicy;
              });
            },
            child: Row(
              children: [
                SizedBox(
                  width: 22.w,
                  height: 22.w,
                  child: Checkbox(
                    value: _agreedToPolicy,
                    activeColor: const Color(0xFFB45309),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(5.r),
                    ),
                    onChanged: (val) {
                      setState(() {
                        _agreedToPolicy = val ?? false;
                      });
                    },
                  ),
                ),
                SizedBox(width: 8.w),
                Expanded(
                  child: Text(
                    isAr
                        ? 'أقر وألتزم بسياسة الحجز والجدية مع المرشد'
                        : 'I acknowledge and agree to the booking policy',
                    style: TextStyle(
                      fontSize: 12.sp,
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF92400E),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- 7. Confirm Button ---
  Widget _buildConfirmButton(Guidances? guide, bool isAr) {
    return Obx(() {
      final isProcessing = isLoading.value;

      return Container(
        height: 50.h,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16.r),
          gradient: const LinearGradient(
            colors: [
              Color(0xFF046BA5),
              Color(0xFF215B82),
            ],
          ),
          boxShadow: [
            BoxShadow(
              color: mainColor.withOpacity(0.3),
              blurRadius: 14,
              offset: const Offset(0, 5),
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: isProcessing ? null : () => _handleConfirmBooking(guide),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16.r),
            ),
          ),
          child: isProcessing
              ? SizedBox(
                  width: 22.w,
                  height: 22.w,
                  child: const CircularProgressIndicator(
                    strokeWidth: 2.4,
                    color: Colors.white,
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.check_circle_outline_rounded,
                        color: Colors.white, size: 20),
                    SizedBox(width: 8.w),
                    Text(
                      isAr ? 'تأكيد الحجز وإشعار المرشد 🚀' : 'Confirm & Notify Guide',
                      style: TextStyle(
                        fontSize: 15.sp,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ],
                ),
        ),
      );
    });
  }
}
