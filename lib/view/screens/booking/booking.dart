import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:pay/pay.dart';
import 'package:syncfusion_flutter_datepicker/datepicker.dart';
import 'package:travelwin/logic/controllers/booking_controller.dart';
import 'package:travelwin/logic/controllers/guidence_controller.dart';
import 'package:travelwin/models/Guidence.dart';
import 'package:travelwin/utils/my_string.dart';
import 'package:travelwin/utils/theme.dart';
import 'package:travelwin/view/screens/tour%20guidiens/widgets.dart';

class Booking extends StatefulWidget {
  const Booking({Key? key}) : super(key: key);

  @override
  State<Booking> createState() => _BookingState();
}

class _BookingState extends State<Booking> {
  final BookingController _bookingController = Get.put(BookingController());
  final TextEditingController _notesController = TextEditingController();
  late final Pay _payClient;

  @override
  void initState() {
    super.initState();
    _payClient = Pay({
      PayProvider.google_pay:
          PaymentConfiguration.fromJsonString(defaultGooglePay),
      PayProvider.apple_pay:
          PaymentConfiguration.fromJsonString(defaultApplePay),
    });
  }

  @override
  void dispose() {
    _notesController.dispose();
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

  Future<void> _handleConfirmBooking(Guidances? guide) async {
    final isAr = Get.locale?.languageCode == 'ar';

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

    isLoading.value = true;

    // Check payment availability
    PayProvider? selectedProvider;
    if (Platform.isAndroid) {
      selectedProvider = PayProvider.google_pay;
    } else if (Platform.isIOS) {
      selectedProvider = PayProvider.apple_pay;
    }

    bool canPay = false;
    if (selectedProvider != null) {
      try {
        canPay = await _payClient.userCanPay(selectedProvider);
      } catch (_) {
        canPay = false;
      }
    }

    if (canPay && selectedProvider != null) {
      try {
        await _payClient.showPaymentSelector(
          selectedProvider,
          [
            PaymentItem(
              label: 'Travel Win - ${guide?.user?.name ?? 'Tour Guide'}',
              amount: _bookingController.price.value,
              type: PaymentItemType.total,
              status: PaymentItemStatus.final_price,
            ),
          ],
        );
      } catch (e) {
        isLoading.value = false;
        // If payment fails or is cancelled
        return;
      }
    }

    // Direct booking confirmation / reservation on server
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
        Get.dialog(
          Dialog(
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22.r),
            ),
            child: Padding(
              padding: EdgeInsets.all(22.w),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 60.w,
                    height: 60.w,
                    decoration: const BoxDecoration(
                      color: Color(0xFFECFDF5),
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.check_circle_rounded,
                      color: Color(0xFF10B981),
                      size: 38,
                    ),
                  ),
                  SizedBox(height: 16.h),
                  Text(
                    isAr ? 'تم تأكيد طلب الحجز بنجاح!' : 'Booking Confirmed!',
                    style: TextStyle(
                      fontSize: 18.sp,
                      fontWeight: FontWeight.bold,
                      color: const Color(0xFF0F172A),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 8.h),
                  Text(
                    isAr
                        ? 'تم إرسال تفاصيل الحجز للمرشد السياحي. يمكنك التنسيق ومحادثته مباشرة عبر قسم الرسائل.'
                        : 'Your booking has been received. You can now coordinate directly with the guide via chat.',
                    style: TextStyle(
                      fontSize: 13.sp,
                      color: const Color(0xFF64748B),
                      height: 1.4,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  SizedBox(height: 20.h),
                  SizedBox(
                    width: double.infinity,
                    height: 44.h,
                    child: ElevatedButton(
                      onPressed: () => Get.back(),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: mainColor,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12.r),
                        ),
                      ),
                      child: Text(
                        isAr ? 'حسناً، فهمت' : 'Great',
                        style: TextStyle(
                          fontSize: 14.sp,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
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

            SizedBox(height: 16.h),

            // 2. DATE SELECTION CARD
            _buildDateSelectionCard(guide, isAr),

            SizedBox(height: 16.h),

            // 3. SPECIAL REQUESTS / NOTES
            _buildNotesCard(isAr),

            SizedBox(height: 16.h),

            // 4. PRICE BREAKDOWN
            _buildPriceBreakdownCard(guide, isAr),

            SizedBox(height: 16.h),

            // 5. SAFETY & GUARANTEE BADGE
            _buildGuaranteeCard(isAr),

            SizedBox(height: 24.h),

            // 6. CONFIRMATION CTA
            _buildConfirmButton(guide, isAr),

            SizedBox(height: 20.h),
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
          // Avatar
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

          // Details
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
                // Language badges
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
      padding: EdgeInsets.all(18.w),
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
                isAr ? 'تواريخ الرحلة 🗓️' : 'Trip Dates 🗓️',
                style: TextStyle(
                  fontSize: 14.5.sp,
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

          // Date Tiles Clickable
          GestureDetector(
            onTap: () => _openDatePicker(guide),
            child: Obx(() {
              final isSelected = _bookingController.selected.value;
              final fromDate = _bookingController.form.value;
              final toDate = _bookingController.to.value;

              return Row(
                children: [
                  // From Date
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

                  // To Date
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

  // --- 3. Notes Card ---
  Widget _buildNotesCard(bool isAr) {
    return Container(
      padding: EdgeInsets.all(18.w),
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
            isAr ? 'ملاحظات أو طلبات خاصة (اختياري)' : 'Special Requests (Optional)',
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

  // --- 4. Price Breakdown Card ---
  Widget _buildPriceBreakdownCard(Guidances? guide, bool isAr) {
    final dailyRate = guide?.salary ?? 0;

    return Container(
      padding: EdgeInsets.all(18.w),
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
              fontSize: 14.5.sp,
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
                      isAr ? 'المجموع النهائي للدفع' : 'Total to Pay',
                      style: TextStyle(
                        fontSize: 15.sp,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    Text(
                      hasSelection ? '\$${total}' : '\$${dailyRate}',
                      style: TextStyle(
                        fontSize: 20.sp,
                        fontWeight: FontWeight.w800,
                        color: mainColor,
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

  // --- 5. Guarantee & Protection Card ---
  Widget _buildGuaranteeCard(bool isAr) {
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 14.w, vertical: 12.h),
      decoration: BoxDecoration(
        color: const Color(0xFFF0FDF4),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: const Color(0xFFBBF7D0)),
      ),
      child: Row(
        children: [
          Container(
            padding: EdgeInsets.all(8.w),
            decoration: const BoxDecoration(
              color: Color(0xFFDCFCE7),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.shield_outlined,
              color: Color(0xFF15803D),
              size: 20,
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isAr ? 'حجزك محمي ومضمون ✦' : 'Safe & Guaranteed ✦',
                  style: TextStyle(
                    fontSize: 12.5.sp,
                    fontWeight: FontWeight.bold,
                    color: const Color(0xFF166534),
                  ),
                ),
                SizedBox(height: 2.h),
                Text(
                  isAr
                      ? 'مبلغ الرحلة يبقى تحت حماية TravelWin حتى إتمام الجولة بنجاح ورضاك الكامل.'
                      : 'Your booking is protected by TravelWin until your trip is completed successfully.',
                  style: TextStyle(
                    fontSize: 11.sp,
                    color: const Color(0xFF15803D).withOpacity(0.9),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // --- 6. Confirm Button ---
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
                      isAr ? 'تأكيد طلب الحجز' : 'Confirm Booking',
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
