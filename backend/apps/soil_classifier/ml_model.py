import tensorflow as tf
import numpy as np
from PIL import Image

# تحميل النموذج
model = tf.keras.models.load_model('apps/soil_classifier/models/soil_classifier_model.keras')

# أسماء الأصناف
class_names = ['تربة سوداء', 'تربه صخريه', 'تربه بنيه', 'التربه العضوية ', 'التربة الصفراء']

# حجم الصورة حسب التدريب
img_height = 180
img_width = 180


# core/ml_model.py

soil_data = {
    'تربة سوداء': {
        'description': 'التربة السوداء غنية بالمواد العضوية والعناصر الغذائية، وتتميز بقدرة عالية على الاحتفاظ بالماء. مناسبة لمعظم المحاصيل الزراعية.',
        'recommended_crops': ['القمح', 'الذرة', 'الخضروات', 'القطن']
    },
    'تربه صخريه': {
        'description': 'التربة الصخرية تحتوي على نسبة عالية من الصخور والحصى، وتصريفها جيد ولكنها فقيرة بالمواد الغذائية. تحتاج إلى تحسين قبل الزراعة.',
        'recommended_crops': ['الصبار', 'الزيتون', 'الزعتر', 'اللوز']
    },
    'تربه بنيه': {
        'description': 'التربة البنية متوسطة الخصوبة، تحتوي على مزيج من الرمل والطين والمواد العضوية. مناسبة للعديد من المحاصيل مع بعض التحسينات.',
        'recommended_crops': ['الشعير', 'البطاطا', 'البصل', 'الفول']
    },
    'التربه العضوية ': {
        'description': 'التربة العضوية غنية جدًا بالمواد العضوية المتحللة، حمضية عادةً وتحتاج إلى تعديل لبعض المحاصيل. ممتازة للخضروات.',
        'recommended_crops': ['الخس', 'السبانخ', 'الجزر', 'النعناع']
    },
    'التربة الصفراء': {
        'description': 'التربة الصفراء تحتوي على نسبة عالية من الطين، لزجة عندما تكون رطبة وتتشقق عند الجفاف. تحتاج إلى تحسين الصرف.',
        'recommended_crops': ['الأرز', 'القطن', 'قصب السكر']
    }
}


def predict_soil_type(img_file):
    img = Image.open(img_file).convert("RGB")
    img = img.resize((img_width, img_height))
    img_array = tf.keras.utils.img_to_array(img)
    img_array = tf.expand_dims(img_array, 0)

    predictions = model.predict(img_array)
    predicted_class = class_names[np.argmax(predictions[0])]
    confidence = tf.nn.softmax(predictions[0])[np.argmax(predictions[0])].numpy()

    soil_info = soil_data.get(predicted_class, {
        'description': 'لا يوجد وصف متاح لهذا النوع.',
        'recommended_crops': []
    })

    return {
        "predicted_class": predicted_class,
        "confidence": float(confidence),
        "description": soil_info['description'],
        "recommended_crops": soil_info['recommended_crops']
    }


