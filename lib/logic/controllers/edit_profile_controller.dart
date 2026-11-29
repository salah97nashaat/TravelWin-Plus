import 'package:flutter/cupertino.dart';
import 'package:get/get.dart';
import 'package:travelwin/utils/my_string.dart';

class EditProfileController extends GetxController {
  final TextEditingController nameController = TextEditingController();
  final TextEditingController ageController = TextEditingController();
  final TextEditingController mobileController = TextEditingController();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController locationController = TextEditingController();
  final TextEditingController genderController = TextEditingController();

  @override
  void onInit() {
    super.onInit();
    _populateData();
  }

  void _populateData() {
    final argumentData = Get.arguments;
    final userData = profile.value.data;

    if (argumentData != null &&
        argumentData is List &&
        argumentData.isNotEmpty &&
        argumentData[0] is Map) {
      final map = argumentData[0] as Map;
      nameController.text = (map['name'] ?? userData?.name ?? '').toString();
      genderController.text = (map['gender'] ??
              (userData?.gender.isNotEmpty == true
                  ? userData!.gender
                  : 'male'.tr))
          .toString();
      ageController.text = (map['age'] ??
              (userData?.age != null && userData!.age != 0
                  ? userData.age.toString()
                  : ''))
          .toString();
      mobileController.text = (map['mobile'] ??
              (userData?.mobile != null && userData!.mobile != 0
                  ? userData.mobile.toString()
                  : ''))
          .toString();
      emailController.text =
          (map['email'] ?? userData?.email ?? '').toString();
      locationController.text =
          (map['location'] ?? userData?.living_country ?? '').toString();
    } else if (userData != null) {
      nameController.text =
          userData.name.toString() == 'null' ? '' : userData.name.toString();
      genderController.text =
          (userData.gender.isNotEmpty && userData.gender != 'null')
              ? userData.gender
              : 'male'.tr;
      ageController.text =
          (userData.age != 0 && userData.age.toString() != 'null')
              ? userData.age.toString()
              : '';
      mobileController.text =
          (userData.mobile != 0 && userData.mobile.toString() != 'null')
              ? userData.mobile.toString()
              : '';
      emailController.text =
          userData.email.toString() == 'null' ? '' : userData.email.toString();
      locationController.text = (userData.living_country.isNotEmpty &&
              userData.living_country != 'null')
          ? userData.living_country
          : '';
    }
  }
}
