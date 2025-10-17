from django.core.cache import cache
from datetime import timedelta
from django.utils.timezone import now
from rest_framework.exceptions import AuthenticationFailed
import pyotp


class LimitLoginAttempt:
    def __init__(self, attempts_limit=5, block_time=15, expire_time=15):
        self.attempts_limit = attempts_limit
        self.block_time = block_time  # دقائق
        self.expire_time = expire_time  # دقائق

    def __call__(self, identifier):
        block_key = f"block_{identifier}"
        if cache.get(block_key):
            return "الحساب مؤقتاً محظور، حاول لاحقاً"
        return None

    def clear(self, identifier):
        cache.delete(f"attempt_{identifier}")

    def attempt(self, identifier):
        attempt_key = f"attempt_{identifier}"
        attempts = cache.get(attempt_key, 0) + 1
        
        if attempts >= self.attempts_limit:
            block_key = f"block_{identifier}"
            cache.set(block_key, True, timeout=self.block_time * 60)
            cache.delete(attempt_key)
            return "تم تجاوز عدد المحاولات، الحساب محظور مؤقتاً"
        
        cache.set(attempt_key, attempts, timeout=self.expire_time * 60)
        return f"بيانات الدخول غير صحيحة، لديك {self.attempts_limit - attempts} محاولات متبقية"
    
    
class OTP_manager:
    def generate_otp(self, identifier):
        otp = pyotp.TOTP(pyotp.random_base32(), interval=300)
        otp_code = otp.now()
        cache.set(identifier, otp_code, 300)
        return otp_code
    
    def verify_otp(self, identifier, otp_code):
        cached_otp = cache.get(identifier)
        if cached_otp and cached_otp == otp_code:
            cache.delete(identifier)
            return True
        return False