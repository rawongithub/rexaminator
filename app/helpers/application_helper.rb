module ApplicationHelper
  def textile(value)
    sanitize RedCloth.new(value.to_s).to_html
  end
end
