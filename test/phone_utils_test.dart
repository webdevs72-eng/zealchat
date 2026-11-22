import 'package:flutter_test/flutter_test.dart';
import 'package:zealchat_flutter/core/utils/phone_utils.dart';

void main() {
  group('PhoneUtils normalization tests', () {
    test('Should handle leading zero', () {
      expect(
        PhoneUtils.toE164('08107760478'),
        '+2348107760478',
      );
      
      expect(
        PhoneUtils.toE164('8107760478'),
        '+2348107760478',
      );
    });

    test('Should recognize same numbers with different formats', () {
      expect(
        PhoneUtils.areEqual('08107760478', '8107760478'),
        true,
      );
      
      expect(
        PhoneUtils.areEqual('+2348107760478', '08107760478'),
        true,
      );
      
      expect(
        PhoneUtils.areEqual('+234 810 776 0478', '08107760478'),
        true,
      );
    });

    test('Should handle already normalized numbers', () {
      expect(
        PhoneUtils.toE164('+2348107760478'),
        '+2348107760478',
      );
    });

    test('Should remove leading zero after country code', () {
      expect(
        PhoneUtils.normalize('+23408107760478'),
        '+2348107760478',
      );
    });

    test('Should remove spaces and special characters', () {
      expect(
        PhoneUtils.normalize('+234 810 776 0478'),
        '+2348107760478',
      );
      
      expect(
        PhoneUtils.normalize('+234-810-776-0478'),
        '+2348107760478',
      );
      
      expect(
        PhoneUtils.normalize('+234 (810) 776-0478'),
        '+2348107760478',
      );
    });

    test('Should validate phone numbers', () {
      expect(PhoneUtils.isValid('+2348107760478'), true);
      expect(PhoneUtils.isValid('08107760478'), true);
      expect(PhoneUtils.isValid('8107760478'), true);
      expect(PhoneUtils.isValid('123'), false); // Too short
      expect(PhoneUtils.isValid('abcd'), false); // Invalid characters
    });

    test('Should convert to display format', () {
      expect(
        PhoneUtils.toDisplayFormat('+2348107760478'),
        '0810 776 0478',
      );
    });
  });
}
