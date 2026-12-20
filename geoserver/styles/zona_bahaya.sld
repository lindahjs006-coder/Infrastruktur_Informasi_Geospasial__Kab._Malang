<?xml version="1.0" encoding="UTF-8"?>
<StyledLayerDescriptor version="1.0.0"
  xmlns="http://www.opengis.net/sld" xmlns:ogc="http://www.opengis.net/ogc"
  xmlns:xlink="http://www.w3.org/1999/xlink" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance"
  xsi:schemaLocation="http://www.opengis.net/sld http://schemas.opengis.net/sld/1.0.0/StyledLayerDescriptor.xsd">
  <NamedLayer>
    <Name>zona_bahaya</Name>
    <UserStyle>
      <Title>Zona bahaya per jenis dan kelas</Title>
      <FeatureTypeStyle>
        <Rule>
          <Name>Tanah Longsor - Rendah</Name><Title>Tanah Longsor - Rendah</Title>
          <ogc:Filter><ogc:And><ogc:PropertyIsEqualTo><ogc:PropertyName>jenis_bahaya</ogc:PropertyName><ogc:Literal>Tanah Longsor</ogc:Literal></ogc:PropertyIsEqualTo><ogc:PropertyIsEqualTo><ogc:PropertyName>kelas</ogc:PropertyName><ogc:Literal>Rendah</ogc:Literal></ogc:PropertyIsEqualTo></ogc:And></ogc:Filter>
          <PolygonSymbolizer>
            <Fill><CssParameter name="fill">#fee391</CssParameter><CssParameter name="fill-opacity">0.65</CssParameter></Fill>
            <Stroke><CssParameter name="stroke">#fee391</CssParameter><CssParameter name="stroke-width">0.3</CssParameter></Stroke>
          </PolygonSymbolizer>
        </Rule>
        <Rule>
          <Name>Tanah Longsor - Sedang</Name><Title>Tanah Longsor - Sedang</Title>
          <ogc:Filter><ogc:And><ogc:PropertyIsEqualTo><ogc:PropertyName>jenis_bahaya</ogc:PropertyName><ogc:Literal>Tanah Longsor</ogc:Literal></ogc:PropertyIsEqualTo><ogc:PropertyIsEqualTo><ogc:PropertyName>kelas</ogc:PropertyName><ogc:Literal>Sedang</ogc:Literal></ogc:PropertyIsEqualTo></ogc:And></ogc:Filter>
          <PolygonSymbolizer>
            <Fill><CssParameter name="fill">#ec7014</CssParameter><CssParameter name="fill-opacity">0.65</CssParameter></Fill>
            <Stroke><CssParameter name="stroke">#ec7014</CssParameter><CssParameter name="stroke-width">0.3</CssParameter></Stroke>
          </PolygonSymbolizer>
        </Rule>
        <Rule>
          <Name>Tanah Longsor - Tinggi</Name><Title>Tanah Longsor - Tinggi</Title>
          <ogc:Filter><ogc:And><ogc:PropertyIsEqualTo><ogc:PropertyName>jenis_bahaya</ogc:PropertyName><ogc:Literal>Tanah Longsor</ogc:Literal></ogc:PropertyIsEqualTo><ogc:PropertyIsEqualTo><ogc:PropertyName>kelas</ogc:PropertyName><ogc:Literal>Tinggi</ogc:Literal></ogc:PropertyIsEqualTo></ogc:And></ogc:Filter>
          <PolygonSymbolizer>
            <Fill><CssParameter name="fill">#8c2d04</CssParameter><CssParameter name="fill-opacity">0.65</CssParameter></Fill>
            <Stroke><CssParameter name="stroke">#8c2d04</CssParameter><CssParameter name="stroke-width">0.3</CssParameter></Stroke>
          </PolygonSymbolizer>
        </Rule>
        <Rule>
          <Name>Banjir - Rendah</Name><Title>Banjir - Rendah</Title>
          <ogc:Filter><ogc:And><ogc:PropertyIsEqualTo><ogc:PropertyName>jenis_bahaya</ogc:PropertyName><ogc:Literal>Banjir</ogc:Literal></ogc:PropertyIsEqualTo><ogc:PropertyIsEqualTo><ogc:PropertyName>kelas</ogc:PropertyName><ogc:Literal>Rendah</ogc:Literal></ogc:PropertyIsEqualTo></ogc:And></ogc:Filter>
          <PolygonSymbolizer>
            <Fill><CssParameter name="fill">#c6dbef</CssParameter><CssParameter name="fill-opacity">0.65</CssParameter></Fill>
            <Stroke><CssParameter name="stroke">#c6dbef</CssParameter><CssParameter name="stroke-width">0.3</CssParameter></Stroke>
          </PolygonSymbolizer>
        </Rule>
        <Rule>
          <Name>Banjir - Sedang</Name><Title>Banjir - Sedang</Title>
          <ogc:Filter><ogc:And><ogc:PropertyIsEqualTo><ogc:PropertyName>jenis_bahaya</ogc:PropertyName><ogc:Literal>Banjir</ogc:Literal></ogc:PropertyIsEqualTo><ogc:PropertyIsEqualTo><ogc:PropertyName>kelas</ogc:PropertyName><ogc:Literal>Sedang</ogc:Literal></ogc:PropertyIsEqualTo></ogc:And></ogc:Filter>
          <PolygonSymbolizer>
            <Fill><CssParameter name="fill">#4292c6</CssParameter><CssParameter name="fill-opacity">0.65</CssParameter></Fill>
            <Stroke><CssParameter name="stroke">#4292c6</CssParameter><CssParameter name="stroke-width">0.3</CssParameter></Stroke>
          </PolygonSymbolizer>
        </Rule>
        <Rule>
          <Name>Banjir - Tinggi</Name><Title>Banjir - Tinggi</Title>
          <ogc:Filter><ogc:And><ogc:PropertyIsEqualTo><ogc:PropertyName>jenis_bahaya</ogc:PropertyName><ogc:Literal>Banjir</ogc:Literal></ogc:PropertyIsEqualTo><ogc:PropertyIsEqualTo><ogc:PropertyName>kelas</ogc:PropertyName><ogc:Literal>Tinggi</ogc:Literal></ogc:PropertyIsEqualTo></ogc:And></ogc:Filter>
          <PolygonSymbolizer>
            <Fill><CssParameter name="fill">#08306b</CssParameter><CssParameter name="fill-opacity">0.65</CssParameter></Fill>
            <Stroke><CssParameter name="stroke">#08306b</CssParameter><CssParameter name="stroke-width">0.3</CssParameter></Stroke>
          </PolygonSymbolizer>
        </Rule>
        <Rule>
          <Name>Banjir Bandang - Rendah</Name><Title>Banjir Bandang - Rendah</Title>
          <ogc:Filter><ogc:And><ogc:PropertyIsEqualTo><ogc:PropertyName>jenis_bahaya</ogc:PropertyName><ogc:Literal>Banjir Bandang</ogc:Literal></ogc:PropertyIsEqualTo><ogc:PropertyIsEqualTo><ogc:PropertyName>kelas</ogc:PropertyName><ogc:Literal>Rendah</ogc:Literal></ogc:PropertyIsEqualTo></ogc:And></ogc:Filter>
          <PolygonSymbolizer>
            <Fill><CssParameter name="fill">#dadaeb</CssParameter><CssParameter name="fill-opacity">0.65</CssParameter></Fill>
            <Stroke><CssParameter name="stroke">#dadaeb</CssParameter><CssParameter name="stroke-width">0.3</CssParameter></Stroke>
          </PolygonSymbolizer>
        </Rule>
        <Rule>
          <Name>Banjir Bandang - Sedang</Name><Title>Banjir Bandang - Sedang</Title>
          <ogc:Filter><ogc:And><ogc:PropertyIsEqualTo><ogc:PropertyName>jenis_bahaya</ogc:PropertyName><ogc:Literal>Banjir Bandang</ogc:Literal></ogc:PropertyIsEqualTo><ogc:PropertyIsEqualTo><ogc:PropertyName>kelas</ogc:PropertyName><ogc:Literal>Sedang</ogc:Literal></ogc:PropertyIsEqualTo></ogc:And></ogc:Filter>
          <PolygonSymbolizer>
            <Fill><CssParameter name="fill">#807dba</CssParameter><CssParameter name="fill-opacity">0.65</CssParameter></Fill>
            <Stroke><CssParameter name="stroke">#807dba</CssParameter><CssParameter name="stroke-width">0.3</CssParameter></Stroke>
          </PolygonSymbolizer>
        </Rule>
        <Rule>
          <Name>Banjir Bandang - Tinggi</Name><Title>Banjir Bandang - Tinggi</Title>
          <ogc:Filter><ogc:And><ogc:PropertyIsEqualTo><ogc:PropertyName>jenis_bahaya</ogc:PropertyName><ogc:Literal>Banjir Bandang</ogc:Literal></ogc:PropertyIsEqualTo><ogc:PropertyIsEqualTo><ogc:PropertyName>kelas</ogc:PropertyName><ogc:Literal>Tinggi</ogc:Literal></ogc:PropertyIsEqualTo></ogc:And></ogc:Filter>
          <PolygonSymbolizer>
            <Fill><CssParameter name="fill">#3f007d</CssParameter><CssParameter name="fill-opacity">0.65</CssParameter></Fill>
            <Stroke><CssParameter name="stroke">#3f007d</CssParameter><CssParameter name="stroke-width">0.3</CssParameter></Stroke>
          </PolygonSymbolizer>
        </Rule>
      </FeatureTypeStyle>
    </UserStyle>
  </NamedLayer>
</StyledLayerDescriptor>