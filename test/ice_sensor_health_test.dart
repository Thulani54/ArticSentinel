import 'package:artic_sentinel/models/dashboard.dart';
import 'package:flutter_test/flutter_test.dart';
void main() {
 test('ice temperature availability preserves missing, real zero and negatives', () {
  final base = {'device_id':'0X000020','device_type':'device3'};
  expect(LatestDeviceData.fromJson(base).missingIceTemperatureSensors.length,4);
  expect(LatestDeviceData.fromJson({...base,'hs_temp':20.0,'ls_temp':0.0,'ice_temp':-15.0,'air_temp':0.0}).missingIceTemperatureSensors,isEmpty);
  expect(LatestDeviceData.fromJson({...base,'hs_temp':20.0,'ice_temp':-15.0,'air_temp':22.0}).missingIceTemperatureSensors,['Low side']);
 });
}
