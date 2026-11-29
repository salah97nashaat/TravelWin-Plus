import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:get/get.dart';
import 'package:travelwin/logic/controllers/guidence_controller.dart';
import 'package:travelwin/models/Guidence.dart';
import 'package:travelwin/view/screens/tour%20guidiens/widgets.dart';
import '../../../routes/routes.dart';
import '../../../utils/my_string.dart';
import '../../../utils/theme.dart';
import '../../../helpers/adv/admob_banner.dart';
import '../../../helpers/adv/admob_native.dart';
import '../../../helpers/helper.dart';

class SearchForTourGuide extends StatefulWidget {
  const SearchForTourGuide({Key? key}) : super(key: key);

  @override
  State<SearchForTourGuide> createState() => _SearchForTourGuideState();
}

class _SearchForTourGuideState extends State<SearchForTourGuide> {
  final TextEditingController _searchController = TextEditingController();
  final GuidenceController _guidenceController =
      Get.isRegistered<GuidenceController>()
          ? Get.find<GuidenceController>()
          : Get.put(GuidenceController());

  String _searchQuery = '';
  String _selectedFilter = 'all'; // 'all', 'licensed', 'car', 'ar', 'en', 'tr', 'fr', 'rus', 'ger'

  @override
  void initState() {
    super.initState();
    _guidenceController.fetchGuidence();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _matchesFilter(Guidances guide, String filter) {
    if (filter == 'all') return true;
    if (filter == 'licensed') return guide.license == true;
    if (filter == 'car') return guide.car == true;

    // Check language codes
    final allLangs = <String>[
      ...(guide.languagesAR ?? []),
      ...(guide.languagesEn ?? []),
    ];

    for (final l in allLangs) {
      final badge = parseLanguageBadge(l);
      if (badge.code.toLowerCase() == filter.toLowerCase()) {
        return true;
      }
    }
    return false;
  }

  bool _matchesSearch(Guidances guide, String query) {
    if (query.isEmpty) return true;
    final q = query.toLowerCase();

    final name = (guide.user?.name ?? '').toLowerCase();
    final placesAr = (guide.placesAR ?? '').toLowerCase();
    final placesEn = (guide.placesEn ?? '').toLowerCase();
    final nationality = (guide.nationality ?? '').toLowerCase();
    final bioAr = (guide.bioAR ?? '').toLowerCase();
    final bioEn = (guide.bioEN ?? '').toLowerCase();

    return name.contains(q) ||
        placesAr.contains(q) ||
        placesEn.contains(q) ||
        nationality.contains(q) ||
        bioAr.contains(q) ||
        bioEn.contains(q);
  }

  List<Guidances> _getFilteredGuides(List<Guidances> allGuides) {
    return allGuides.where((g) {
      final matchesF = _matchesFilter(g, _selectedFilter);
      final matchesS = _matchesSearch(g, _searchQuery);
      return matchesF && matchesS;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Get.locale?.languageCode == 'ar';

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      bottomNavigationBar: const AdmobBannerUi(),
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
          isAr ? 'المرشدين السياحيين' : 'Find a Tour Guide',
          style: TextStyle(
            color: const Color(0xFF0F172A),
            fontSize: 17.sp,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          // "Join as Guide" CTA Pill
          Padding(
            padding: EdgeInsetsDirectional.only(end: 14.w),
            child: Center(
              child: GestureDetector(
                onTap: () {
                  if (!checkLogin(
                    message: isAr
                        ? 'يرجى تسجيل الدخول أولاً للانضمام كمرشد سياحي معتمد'
                        : 'Please sign in to join as a tour guide',
                  )) return;

                  Get.toNamed(Routes.signUpAsGuide);
                },
                child: Container(
                  padding:
                      EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
                  decoration: BoxDecoration(
                    color: const Color(0xFFE0F2FE),
                    borderRadius: BorderRadius.circular(20.r),
                    border: Border.all(color: const Color(0xFFBAE6FD)),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.badge_outlined,
                        size: 14.sp,
                        color: const Color(0xFF0284C7),
                      ),
                      SizedBox(width: 4.w),
                      Text(
                        isAr ? 'انضم كمرشد' : 'Join as Guide',
                        style: TextStyle(
                          color: const Color(0xFF0369A1),
                          fontSize: 11.5.sp,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          // SEARCH & FILTER HEADER
          Container(
            color: Colors.white,
            padding: EdgeInsets.fromLTRB(16.w, 12.h, 16.w, 14.h),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Modern Search Input
                Container(
                  height: 46.h,
                  decoration: BoxDecoration(
                    color: const Color(0xFFF1F5F9),
                    borderRadius: BorderRadius.circular(14.r),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: TextField(
                    controller: _searchController,
                    onChanged: (val) {
                      setState(() {
                        _searchQuery = val.trim();
                      });
                    },
                    style: TextStyle(
                      fontSize: 13.5.sp,
                      color: const Color(0xFF0F172A),
                    ),
                    decoration: InputDecoration(
                      hintText: isAr
                          ? 'ابحث باسم المرشد، المدينة، أو الدولة...'
                          : 'Search by guide name, city, nationality...',
                      hintStyle: TextStyle(
                        fontSize: 12.5.sp,
                        color: const Color(0xFF94A3B8),
                      ),
                      prefixIcon: Icon(
                        Icons.search_rounded,
                        color: const Color(0xFF64748B),
                        size: 20.sp,
                      ),
                      suffixIcon: _searchQuery.isNotEmpty
                          ? IconButton(
                              icon: Icon(
                                Icons.close_rounded,
                                size: 18.sp,
                                color: const Color(0xFF64748B),
                              ),
                              onPressed: () {
                                _searchController.clear();
                                setState(() {
                                  _searchQuery = '';
                                });
                              },
                            )
                          : null,
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.symmetric(
                          horizontal: 14.w, vertical: 12.h),
                    ),
                  ),
                ),

                SizedBox(height: 12.h),

                // Horizontal Filter Chips
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: [
                      _buildFilterChip(
                        id: 'all',
                        label: isAr ? 'الكل' : 'All',
                        icon: Icons.grid_view_rounded,
                      ),
                      SizedBox(width: 8.w),
                      _buildFilterChip(
                        id: 'licensed',
                        label: isAr ? 'مرخص رسمياً 🎖️' : 'Licensed 🎖️',
                      ),
                      SizedBox(width: 8.w),
                      _buildFilterChip(
                        id: 'car',
                        label: isAr ? 'سيارة خاصة 🚗' : 'Private Car 🚗',
                      ),
                      SizedBox(width: 8.w),
                      // Requested Language shortcuts: EN, AR, TR, FR, RUS, GER
                      _buildFilterChip(
                        id: 'ar',
                        label: 'AR 🇸🇦',
                      ),
                      SizedBox(width: 8.w),
                      _buildFilterChip(
                        id: 'en',
                        label: 'EN 🇬🇧',
                      ),
                      SizedBox(width: 8.w),
                      _buildFilterChip(
                        id: 'tr',
                        label: 'TR 🇹🇷',
                      ),
                      SizedBox(width: 8.w),
                      _buildFilterChip(
                        id: 'fr',
                        label: 'FR 🇫🇷',
                      ),
                      SizedBox(width: 8.w),
                      _buildFilterChip(
                        id: 'rus',
                        label: 'RUS 🇷🇺',
                      ),
                      SizedBox(width: 8.w),
                      _buildFilterChip(
                        id: 'ger',
                        label: 'GER 🇩🇪',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // GUIDES LIST / EMPTY STATE
          Expanded(
            child: Obx(() {
              final allGuides = guidence.value.guidances ?? [];
              final filtered = _getFilteredGuides(allGuides);

              if (allGuides.isEmpty) {
                return Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      CircularProgressIndicator(color: mainColor),
                      SizedBox(height: 12.h),
                      Text(
                        isAr ? 'جاري تحميل المرشدين...' : 'Loading guides...',
                        style: TextStyle(
                          color: const Color(0xFF64748B),
                          fontSize: 13.sp,
                        ),
                      ),
                    ],
                  ),
                );
              }

              if (filtered.isEmpty) {
                return Center(
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 30.w),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 80.w,
                          height: 80.w,
                          decoration: const BoxDecoration(
                            color: Color(0xFFF1F5F9),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.person_search_rounded,
                            size: 40.sp,
                            color: const Color(0xFF94A3B8),
                          ),
                        ),
                        SizedBox(height: 16.h),
                        Text(
                          isAr
                              ? 'لم نجد مرشدين مطابقين لبحثك'
                              : 'No tour guides found',
                          style: TextStyle(
                            fontSize: 16.sp,
                            fontWeight: FontWeight.bold,
                            color: const Color(0xFF1E293B),
                          ),
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: 6.h),
                        Text(
                          isAr
                              ? 'جرب البحث باسم آخر أو إزالة الفلاتر المحددة'
                              : 'Try searching with different terms or reset filters',
                          style: TextStyle(
                            fontSize: 12.5.sp,
                            color: const Color(0xFF64748B),
                          ),
                          textAlign: TextAlign.center,
                        ),
                        SizedBox(height: 18.h),
                        ElevatedButton.icon(
                          onPressed: () {
                            _searchController.clear();
                            setState(() {
                              _searchQuery = '';
                              _selectedFilter = 'all';
                            });
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: mainColor,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12.r),
                            ),
                            padding: EdgeInsets.symmetric(
                                horizontal: 18.w, vertical: 10.h),
                          ),
                          icon: Icon(Icons.refresh_rounded,
                              size: 16.sp, color: Colors.white),
                          label: Text(
                            isAr ? 'إعادة ضبط البحث' : 'Reset Filters',
                            style: TextStyle(
                                fontSize: 13.sp, color: Colors.white),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }

              return RefreshIndicator(
                color: mainColor,
                onRefresh: () async {
                  await _guidenceController.fetchGuidence();
                },
                child: ListView.separated(
                  physics: const AlwaysScrollableScrollPhysics(
                      parent: BouncingScrollPhysics()),
                  padding: EdgeInsets.only(top: 8.h, bottom: 20.h),
                  itemCount: filtered.length,
                  separatorBuilder: (context, index) {
                    if (index == 0) {
                      return const AdmobNativeUi();
                    }
                    return const SizedBox.shrink();
                  },
                  itemBuilder: (context, index) {
                    final guide = filtered[index];
                    return TourGuyWidget(
                      index: index,
                      guide: guide,
                    );
                  },
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterChip({
    required String id,
    required String label,
    IconData? icon,
  }) {
    final bool isSelected = _selectedFilter == id;

    return GestureDetector(
      onTap: () {
        setState(() {
          _selectedFilter = id;
        });
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 7.h),
        decoration: BoxDecoration(
          color: isSelected ? mainColor : Colors.white,
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(
            color: isSelected ? mainColor : const Color(0xFFE2E8F0),
            width: 1.2,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: mainColor.withOpacity(0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  ),
                ]
              : [],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(
                icon,
                size: 13.sp,
                color: isSelected ? Colors.white : const Color(0xFF64748B),
              ),
              SizedBox(width: 5.w),
            ],
            Text(
              label,
              style: TextStyle(
                fontSize: 12.sp,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                color: isSelected ? Colors.white : const Color(0xFF334155),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
