"""Build from project root with python3 -B art/kirana/build.py (NumPy)."""
from face import face
from hair import hair
from mesh import export
from body import layers
from outfit import outfit

face()
hair()
layers()
outfit()
export()
