from rest_framework import serializers
from django.core.validators import validate_email
from django.core.exceptions import ValidationError

class PasswordValidator:
    def __init__(self, min_length=8, max_length=64, upper=True, lower=True, number=True, special=False):
        self.min_length = min_length
        self.max_length = max_length
        self.upper = upper
        self.lower = lower
        self.number = number
        self.special = special

    def __call__(self, value):
        if len(value) < self.min_length:
            raise serializers.ValidationError(f"يجب أن تكون كلمة المرور على الأقل {self.min_length} أحرف")
        if len(value) > self.max_length:
            raise serializers.ValidationError(f"يجب أن لا تتجاوز كلمة المرور {self.max_length} أحرف")
        if self.upper and not any(c.isupper() for c in value):
            raise serializers.ValidationError("يجب أن تحتوي كلمة المرور على حرف كبير واحد على الأقل")
        if self.lower and not any(c.islower() for c in value):
            raise serializers.ValidationError("يجب أن تحتوي كلمة المرور على حرف صغير واحد على الأقل")
        if self.number and not any(c.isdigit() for c in value):
            raise serializers.ValidationError("يجب أن تحتوي كلمة المرور على رقم واحد على الأقل")
        return value

class EmailValidator:
    def __call__(self, value):
        try:
            validate_email(value)
        except ValidationError:
            raise serializers.ValidationError("بريد إلكتروني غير صالح")
        return value