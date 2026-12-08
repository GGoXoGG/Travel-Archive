import 'package:integration_test/integration_test_driver.dart';

Future<void> main() => integrationDriver(
  writeResponseOnFailure: true,
  responseDataCallback: (data) => writeResponseData(
    data,
    testOutputFilename: 'city_poi_discovery',
    destinationDirectory: 'build/poi-discovery-evidence',
  ),
);
