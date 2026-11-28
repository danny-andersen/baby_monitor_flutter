final String bleDeviceName = "BABY-CAM";
final int scanTimeout = 5; // seconds
final int bleTimeout = 20; // seconds
final String serviceUuid = "eec92d76-cd4c-11f1-af21-f3e1dac929ce";
final String ipCharUuid = "1619f964-cd4d-11f1-a700-d75a9d7a034d";
final String audioUuid = "299ad1ac-cd4d-11f1-8d23-f785dd1c86de";

final String aesKeyHex =
    ("f82b9e8c566c1bef"
    "7b581bdfdf6dda4e"
    "37b0018a03b2f8c2"
    "35a117d6bb100a7e");

// AES parameters
const int nonceSize = 12;
const int tagSize = 16;
