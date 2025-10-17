import requests

def get_weather_for_governate(city):
    try:
        url = "http://api.weatherapi.com/v1/current.json"
        params = {
            "key": "2e36b23427e74a17b84214516251704",  # استبدله بمفتاحك الحقيقي
            "q": city,
            "lang": "ar"
        }
        response = requests.get(url, params=params)
        if response.status_code == 200:
            data = response.json()
            return {
                "temperature_c": data["current"]["temp_c"],
                "condition": data["current"]["condition"]["text"],
                "icon": data["current"]["condition"]["icon"],
                "humidity": data["current"]["humidity"],
                "wind_kph": data["current"]["wind_kph"],
                "localtime": data["location"]["localtime"]
            }
        else:
            return {"error": " لم نتمكن من العثور على الطقس للمدينة المحددة. يرجى التأكد من صحة الاسم. "}
    except Exception as e:
        return {"error": str(e)}
