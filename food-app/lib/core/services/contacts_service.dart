import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:permission_handler/permission_handler.dart';

class ContactsService {
  static Future<bool> requestPermission() async {
    return await Permission.contacts.request().isGranted;
  }

  static Future<List<String>> getNormalizedContacts() async {
    try {
      // Check permission
      if (await Permission.contacts.isGranted) {
        // Fetch contacts with properties
        List<Contact> contacts = await FlutterContacts.getContacts(withProperties: true);
        
        List<String> phoneNumbers = [];
        for (var contact in contacts) {
          for (var phone in contact.phones) {
            String number = phone.number.replaceAll(RegExp(r'\D'), '');
            if (number.length >= 10) {
              phoneNumbers.add(number);
            }
          }
        }
        return phoneNumbers.toSet().toList(); // Unique numbers
      } else {
        return [];
      }
    } catch (e) {
      print('Error fetching contacts: $e');
      return [];
    }
  }
}
