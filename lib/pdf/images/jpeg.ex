defmodule Pdf.Images.JPEG do
  @moduledoc false

  import Pdf.Utils

  alias Pdf.{Array, Dictionary, ImageRef}

  defstruct bit_depth: nil,
            height: nil,
            width: nil,
            color_type: nil,
            image_data: <<>>

  @doc "Reads the JPEG frame dimensions, sample precision and component count."
  def decode(image_data) do
    case FormatParser.parse(image_data) do
      %FormatParser.Image{
        format: :jpg,
        width_px: width,
        height_px: height,
        intrinsics: %{frames: [frame | _]}
      }
      when is_integer(height) and height > 0 and width > 0 ->
        %__MODULE__{
          bit_depth: frame.sample_precision,
          height: height,
          width: width,
          color_type: frame.component_count
        }

      _ ->
        {:error, :parse_error}
    end
  end

  def prepare_image(image_data) do
    %__MODULE__{bit_depth: bit_depth, height: height, width: width, color_type: color_type} =
      decode(image_data)

    build_dictionary(%ImageRef{
      bits: bit_depth,
      height: height,
      width: width,
      color_type: color_type,
      data: image_data,
      size: byte_size(image_data)
    })
  end

  def build_dictionary(%ImageRef{} = image) do
    %{bits: bit_depth, width: width, height: height, color_type: color_type, size: size} = image

    image_dic =
      Dictionary.new(%{
        "Type" => n("XObject"),
        "Subtype" => n("Image"),
        "ColorSpace" => get_colorspace(color_type),
        "BitsPerComponent" => bit_depth,
        "Width" => width,
        "Height" => height,
        "Length" => size,
        "Filter" => Array.new([n("DCTDecode")])
      })

    image_dic =
      if color_type == 4 do
        # Invert colours, See :4.8.4 of the spec
        Dictionary.put(image_dic, "Decode", Array.new([1, 0, 1, 0, 1, 0, 1, 0]))
      else
        image_dic
      end

    %{image | dictionary: image_dic}
  end

  defp get_colorspace(0), do: n("DeviceGray")
  defp get_colorspace(1), do: n("DeviceGray")
  defp get_colorspace(2), do: n("DeviceGray")
  defp get_colorspace(3), do: n("DeviceRGB")
  defp get_colorspace(4), do: n("DeviceCMYK")
  defp get_colorspace(_), do: raise("Unsupported number of JPG color_type")
end
