# Writes data.js (base64 data URIs) so the HTML works from file:// without WebGL texture taint.
import base64, json, os
H = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
b = lambda f, m: 'data:%s;base64,%s' % (m, base64.b64encode(open(os.path.join(H, f), 'rb').read()).decode())
meta = json.load(open(os.path.join(H, 'meta.json')))
open(os.path.join(H, 'data.js'), 'w').write('window.KIN=' + json.dumps(dict(
    dem=dict(cop=b('kinabalu_dem_cop.png', 'image/png'), srtm=b('kinabalu_dem_srtm.png', 'image/png')), tex=b('kinabalu_s2.jpg', 'image/jpeg'), meta=meta)) + ';\n')
