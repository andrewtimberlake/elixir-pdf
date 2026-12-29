defmodule Pdf.Images.JPEGTest do
  use Pdf.Case, async: true

  alias Pdf.Images.JPEG

  test "decode/1" do
    assert %{bit_depth: 8, height: 75, width: 100, color_type: 3} =
             JPEG.decode(File.read!(fixture("rgb.jpg")))

    assert %{bit_depth: 8, height: 75, width: 100, color_type: 4} =
             JPEG.decode(File.read!(fixture("cmyk.jpg")))

    assert %{bit_depth: 8, height: 75, width: 100, color_type: 1} =
             JPEG.decode(File.read!(fixture("grayscale.jpg")))
  end

  test "accepts marker fill bytes before an application segment" do
    <<255, 216, rest::binary>> = File.read!(fixture("rgb.jpg"))

    assert %JPEG{width: 100, height: 75, bit_depth: 8, color_type: 3} =
             JPEG.decode(<<255, 216, 255, rest::binary>>)
  end

  test "rejects a truncated segment or missing frame" do
    assert {:error, :parse_error} = JPEG.decode(<<255, 216, 255, 224, 0, 20, 1>>)
    assert {:error, :parse_error} = JPEG.decode(<<255, 216, 255, 217>>)
  end
end
