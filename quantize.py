# quantize.py - Dynamic INT8 Quantization for Indra OCR
import onnx
from onnxruntime.quantization import quantize_dynamic, QuantType

models = ["det.onnx", "orient.onnx", "rec_world.onnx", "rec.onnx"]

for m in models:
    input_path = f"assets/models/{m}"
    output_path = f"assets/models/{m.replace('.onnx', '_int8.onnx')}"
    print(f"Quantizing {m} -> {output_path}...")
    quantize_dynamic(
        model_input=input_path,
        model_output=output_path,
        weight_type=QuantType.QUInt8,
    )
print("Quantization complete.")
