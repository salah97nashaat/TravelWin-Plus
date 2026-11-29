import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_svg/svg.dart';
import 'package:get/get.dart';
import 'package:smooth_star_rating_null_safety/smooth_star_rating_null_safety.dart';
import 'package:travelwin/logic/controllers/guidence_controller.dart';
import 'package:travelwin/logic/controllers/chat_controller.dart';
import 'package:travelwin/models/Guidence.dart';
import 'package:travelwin/routes/routes.dart';
import 'package:travelwin/services/profile_services.dart';
import 'package:travelwin/utils/my_string.dart';
import 'package:travelwin/utils/theme.dart';
import 'package:travelwin/helpers/helper.dart';

class LanguageBadgeData {
  final String code; // 'EN', 'AR', 'TR', 'FR', 'RUS', 'GER'
  final String flag;
  final Color bg;
  final Color text;

  const LanguageBadgeData({
    required this.code,
    required this.flag,
    required this.bg,
    required this.text,
  });
}

LanguageBadgeData parseLanguageBadge(String raw) {
  final s = raw.trim().toLowerCase();
  if (s == 'ar' || s.contains('عرب') || s.contains('arabic')) {
    return const LanguageBadgeData(
      code: 'AR',
      flag: '🇸🇦',
      bg: Color(0xFFECFDF5),
      text: Color(0xFF065F46),
    );
  }
  if (s == 'en' ||
      s.contains('إنجل') ||
      s.contains('انجل') ||
      s.contains('english') ||
      s.contains('eng')) {
    return const LanguageBadgeData(
      code: 'EN',
      flag: '🇬🇧',
      bg: Color(0xFFEFF6FF),
      text: Color(0xFF1E40AF),
    );
  }
  if (s == 'tr' ||
      s.contains('ترك') ||
      s.contains('turkish') ||
      s.contains('turk')) {
    return const LanguageBadgeData(
      code: 'TR',
      flag: '🇹🇷',
      bg: Color(0xFFFEF2F2),
      text: Color(0xFF991B1B),
    );
  }
  if (s == 'fr' || s.contains('فرنس') || s.contains('french')) {
    return const LanguageBadgeData(
      code: 'FR',
      flag: '🇫🇷',
      bg: Color(0xFFEEF2FF),
      text: Color(0xFF3730A3),
    );
  }
  if (s == 'rus' ||
      s == 'ru' ||
      s.contains('روس') ||
      s.contains('russian')) {
    return const LanguageBadgeData(
      code: 'RUS',
      flag: '🇷🇺',
      bg: Color(0xFFFFF1F2),
      text: Color(0xFF9F1239),
    );
  }
  if (s == 'ger' ||
      s == 'de' ||
      s.contains('ألمان') ||
      s.contains('المان') ||
      s.contains('german') ||
      s.contains('deutsch')) {
    return const LanguageBadgeData(
      code: 'GER',
      flag: '🇩🇪',
      bg: Color(0xFFFEFCE8),
      text: Color(0xFF854D0E),
    );
  }

  // Fallback
  final clean =
      s.length <= 3 ? s.toUpperCase() : s.substring(0, 3).toUpperCase();
  return LanguageBadgeData(
    code: clean,
    flag: '🌐',
    bg: const Color(0xFFF1F5F9),
    text: const Color(0xFF475569),
  );
}

class TourGuyWidget extends StatelessWidget {
  final int index;
  final Guidances? guide;

  const TourGuyWidget({
    super.key,
    required this.index,
    this.guide,
  });

  @override
  Widget build(BuildContext context) {
    final isAr = Get.locale?.languageCode == 'ar';
    final currentGuide = guide ?? guidence.value.guidances![index];

    // Calculate age safely
    String ageText = '';
    if (currentGuide.user?.age != null &&
        currentGuide.user!.age!.trim().isNotEmpty) {
      try {
        final birthDate = DateTime.parse(currentGuide.user!.age!);
        final years = (DateTime.now().difference(birthDate).inDays / 365).floor();
        if (years > 0 && years < 100) {
          ageText = '$years ${'Years old'.tr}';
        }
      } catch (_) {}
    }

    // Languages list
    final rawLanguages = isAr
        ? (currentGuide.languagesAR ?? [])
        : (currentGuide.languagesEn ?? currentGuide.languagesAR ?? []);
    final List<LanguageBadgeData> languageBadges = [];
    for (final l in rawLanguages) {
      if (l.trim().isNotEmpty) {
        languageBadges.add(parseLanguageBadge(l));
      }
    }

    // Bio
    final bio = isAr
        ? (currentGuide.bioAR ?? '')
        : (currentGuide.bioEN ?? currentGuide.bioAR ?? '');

    // Places / coverage
    final places = isAr
        ? (currentGuide.placesAR ?? '')
        : (currentGuide.placesEn ?? currentGuide.placesAR ?? '');

    final double rating = double.tryParse(currentGuide.rate?.toString() ?? '5') ?? 5.0;

    return Container(
      margin: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22.r),
        border: Border.all(color: const Color(0xFFF1F5F9), width: 1.2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF1E293B).withOpacity(0.06),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // 1. TOP HEADER (Avatar + Info + Favorite)
          Padding(
            padding: EdgeInsets.fromLTRB(16.w, 16.h, 16.w, 12.h),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Avatar with Online dot & Verified border
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 66.w,
                      height: 66.w,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: currentGuide.license == true
                              ? const Color(0xFF0284C7)
                              : mainColor.withOpacity(0.2),
                          width: 2,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ClipOval(
                        child: currentGuide.user?.image != null &&
                                currentGuide.user!.image!.trim().isNotEmpty
                            ? Image.network(
                                currentGuide.user!.image!,
                                fit: BoxFit.cover,
                                errorBuilder: (_, __, ___) => Image.asset(
                                  'assets/images/user.png',
                                  fit: BoxFit.cover,
                                ),
                              )
                            : Image.asset(
                                'assets/images/user.png',
                                fit: BoxFit.cover,
                              ),
                      ),
                    ),
                    // Green available dot
                    Positioned(
                      bottom: 2,
                      right: isAr ? null : 2,
                      left: isAr ? 2 : null,
                      child: Container(
                        width: 13.w,
                        height: 13.w,
                        decoration: BoxDecoration(
                          color: const Color(0xFF10B981),
                          shape: BoxShape.circle,
                          border: Border.all(color: Colors.white, width: 2),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF10B981).withOpacity(0.5),
                              blurRadius: 4,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                SizedBox(width: 14.w),

                // Name, Badges, and Rating
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              currentGuide.user?.name ?? '',
                              style: TextStyle(
                                fontSize: 16.sp,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFF0F172A),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (currentGuide.license == true) ...[
                            SizedBox(width: 6.w),
                            Container(
                              padding: EdgeInsets.symmetric(
                                  horizontal: 6.w, vertical: 2.h),
                              decoration: BoxDecoration(
                                color: const Color(0xFFE0F2FE),
                                borderRadius: BorderRadius.circular(6.r),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    Icons.verified_rounded,
                                    color: const Color(0xFF0284C7),
                                    size: 13.sp,
                                  ),
                                  SizedBox(width: 3.w),
                                  Text(
                                    isAr ? 'مرخّص' : 'Licensed',
                                    style: TextStyle(
                                      fontSize: 10.sp,
                                      fontWeight: FontWeight.bold,
                                      color: const Color(0xFF0284C7),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),

                      SizedBox(height: 4.h),

                      // Nationality & Age
                      Row(
                        children: [
                          Icon(
                            Icons.public_rounded,
                            size: 13.sp,
                            color: const Color(0xFF64748B),
                          ),
                          SizedBox(width: 4.w),
                          Text(
                            currentGuide.nationality ?? '',
                            style: TextStyle(
                              fontSize: 12.sp,
                              color: const Color(0xFF64748B),
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (ageText.isNotEmpty) ...[
                            Text(
                              ' • $ageText',
                              style: TextStyle(
                                fontSize: 12.sp,
                                color: const Color(0xFF94A3B8),
                              ),
                            ),
                          ],
                        ],
                      ),

                      SizedBox(height: 6.h),

                      // Rating & Trips Count
                      Row(
                        children: [
                          SmoothStarRating(
                            allowHalfRating: true,
                            defaultIconData: Icons.star_border_rounded,
                            filledIconData: Icons.star_rate_rounded,
                            halfFilledIconData: Icons.star_half_rounded,
                            onRatingChanged: (_) {},
                            starCount: 5,
                            rating: rating,
                            size: 14.sp,
                            color: const Color(0xFFF59E0B),
                            borderColor: const Color(0xFFF59E0B),
                          ),
                          SizedBox(width: 6.w),
                          Text(
                            rating.toStringAsFixed(1),
                            style: TextStyle(
                              fontSize: 12.sp,
                              fontWeight: FontWeight.bold,
                              color: const Color(0xFF1E293B),
                            ),
                          ),
                          Text(
                            ' (${currentGuide.trips_count ?? 0} ${'Trip'.tr})',
                            style: TextStyle(
                              fontSize: 11.5.sp,
                              color: const Color(0xFF64748B),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                // Favorite Button
                IconButton(
                  onPressed: () {
                    if (!checkLogin(
                      message: isAr
                          ? 'يرجى تسجيل الدخول لحفظ المرشد في قائمة المفضلة'
                          : 'Please sign in to add to favorites',
                    )) return;

                    final GuidenceController controller = GuidenceController();
                    RemoteServices.addGuideToFav(currentGuide.id).then((value) async {
                      if (value.statusCode == 200) {
                        controller.fetchGuidence();
                        favoriteModel.value = (await RemoteServices.fetchFavorite())!;
                      }
                    });
                  },
                  icon: Icon(
                    currentGuide.is_favorite == true
                        ? Icons.favorite_rounded
                        : Icons.favorite_border_rounded,
                    color: currentGuide.is_favorite == true
                        ? const Color(0xFFEF4444)
                        : const Color(0xFF94A3B8),
                    size: 24.sp,
                  ),
                  splashRadius: 20.r,
                ),
              ],
            ),
          ),

          // 2. BIO (if available)
          if (bio.trim().isNotEmpty) ...[
            Padding(
              padding: EdgeInsets.symmetric(horizontal: 16.w),
              child: Text(
                bio.trim(),
                style: TextStyle(
                  fontSize: 12.sp,
                  color: const Color(0xFF475569),
                  height: 1.4,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            SizedBox(height: 10.h),
          ],

          // 3. HIGHLIGHT BADGES: Languages (EN, AR, TR...) + Vehicle + Coverage
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w),
            child: Wrap(
              spacing: 6.w,
              runSpacing: 6.h,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                // Vehicle Badge
                Container(
                  padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                  decoration: BoxDecoration(
                    color: currentGuide.car == true
                        ? const Color(0xFFEFF6FF)
                        : const Color(0xFFF8FAFC),
                    borderRadius: BorderRadius.circular(8.r),
                    border: Border.all(
                      color: currentGuide.car == true
                          ? const Color(0xFFBFDBFE)
                          : const Color(0xFFE2E8F0),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        currentGuide.car == true
                            ? Icons.directions_car_filled_rounded
                            : Icons.directions_walk_rounded,
                        size: 13.sp,
                        color: currentGuide.car == true
                            ? const Color(0xFF2563EB)
                            : const Color(0xFF64748B),
                      ),
                      SizedBox(width: 4.w),
                      Text(
                        currentGuide.car == true
                            ? (isAr ? 'مع سيارة خاصة' : 'With Car')
                            : (isAr ? 'جولات مشي' : 'Walking Tours'),
                        style: TextStyle(
                          fontSize: 11.sp,
                          fontWeight: FontWeight.w600,
                          color: currentGuide.car == true
                            ? const Color(0xFF1D4ED8)
                            : const Color(0xFF475569),
                        ),
                      ),
                    ],
                  ),
                ),

                // Coverage Places Badge
                if (places.trim().isNotEmpty)
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 4.h),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBEB),
                      borderRadius: BorderRadius.circular(8.r),
                      border: Border.all(color: const Color(0xFFFDE68A)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.location_on_rounded,
                          size: 12.sp,
                          color: const Color(0xFFD97706),
                        ),
                        SizedBox(width: 3.w),
                        Text(
                          places,
                          style: TextStyle(
                            fontSize: 11.sp,
                            fontWeight: FontWeight.w600,
                            color: const Color(0xFFB45309),
                          ),
                        ),
                      ],
                    ),
                  ),

                // Requested Language Badges (EN, AR, TR, FR, RUS, GER)
                ...languageBadges.map((badge) {
                  return Container(
                    padding:
                        EdgeInsets.symmetric(horizontal: 7.w, vertical: 3.5.h),
                    decoration: BoxDecoration(
                      color: badge.bg,
                      borderRadius: BorderRadius.circular(8.r),
                      border: Border.all(color: badge.text.withOpacity(0.25)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          badge.flag,
                          style: TextStyle(fontSize: 10.sp),
                        ),
                        SizedBox(width: 3.w),
                        Text(
                          badge.code,
                          style: TextStyle(
                            fontSize: 10.5.sp,
                            fontWeight: FontWeight.bold,
                            color: badge.text,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ],
            ),
          ),

          SizedBox(height: 14.h),

          // Divider
          Container(
            height: 1,
            color: const Color(0xFFF1F5F9),
          ),

          // 4. BOTTOM ACTION BAR (Daily Price + Chat Button + Book Button)
          Padding(
            padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 12.h),
            child: Row(
              children: [
                // Price per day
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.baseline,
                      textBaseline: TextBaseline.alphabetic,
                      children: [
                        Text(
                          '\$${currentGuide.salary ?? 0}',
                          style: TextStyle(
                            fontSize: 19.sp,
                            fontWeight: FontWeight.w800,
                            color: mainColor,
                          ),
                        ),
                        SizedBox(width: 3.w),
                        Text(
                          isAr ? '/ يوم' : '/ day',
                          style: TextStyle(
                            fontSize: 11.5.sp,
                            color: const Color(0xFF64748B),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                const Spacer(),

                // Direct Chat Button
                GestureDetector(
                  onTap: () async {
                    if (!checkLogin(
                      message: isAr
                          ? 'يرجى تسجيل الدخول لمراسلة المرشد السياحي عبر الشات'
                          : 'Please sign in to chat with the tour guide',
                    )) return;

                    showLoaderDialog();
                    await RemoteServices.fetchChatMessages(
                            currentGuide.user!.id)
                        .then((value) {
                      Get.back();
                      guideName.value = currentGuide.user!.name!;
                      guideImage.value = currentGuide.user!.image!;
                      guidenceId.value = currentGuide.user!.id!.toInt();
                      guidePhone.value = currentGuide.user?.mobile != null
                          ? currentGuide.user!.mobile.toString()
                          : '';
                      chatSubtitle.value =
                          isAr ? 'مرشد سياحي معتمد' : 'Verified Tour Guide';
                      final chatCtrl = Get.isRegistered<ChatController>()
                          ? Get.find<ChatController>()
                          : Get.put(ChatController());
                      chatCtrl.loadMessages();
                      Get.toNamed(Routes.ChatScreen);
                    });
                  },
                  child: Container(
                    width: 44.w,
                    height: 44.w,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(14.r),
                      border: Border.all(color: const Color(0xFFDBEAFE)),
                    ),
                    child: Center(
                      child: SvgPicture.asset(
                        'assets/images/send 3.svg',
                        height: 18.sp,
                        colorFilter: const ColorFilter.mode(
                          Color(0xFF2563EB),
                          BlendMode.srcIn,
                        ),
                      ),
                    ),
                  ),
                ),

                SizedBox(width: 8.w),

                // Book Guide Button
                GestureDetector(
                  onTap: () {
                    if (!checkLogin(
                      message: isAr
                          ? 'يرجى تسجيل الدخول لتأكيد حجز المرشد السياحي'
                          : 'Please sign in to book a tour guide',
                    )) return;

                    final originalIndex = guidence.value.guidances
                            ?.indexWhere((g) => g.id == currentGuide.id) ??
                        index;
                    guidenceId.value = currentGuide.id!;
                    guidenceIndex.value =
                        originalIndex >= 0 ? originalIndex : index;
                    Get.toNamed(Routes.booking);
                  },
                  child: Container(
                    height: 44.w,
                    padding: EdgeInsets.symmetric(horizontal: 18.w),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(14.r),
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFF046BA5),
                          Color(0xFF215B82),
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: mainColor.withOpacity(0.25),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Book Trip'.tr,
                          style: TextStyle(
                            fontSize: 14.sp,
                            fontWeight: FontWeight.w700,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(width: 6.w),
                        Icon(
                          isAr
                              ? Icons.arrow_back_rounded
                              : Icons.arrow_forward_rounded,
                          size: 16.sp,
                          color: Colors.white,
                        ),
                      ],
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
}
