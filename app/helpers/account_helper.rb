module AccountHelper
  def ace_avatar(ace)
    color = ace.avatar_color.presence_in(Ace::AVATAR_COLORS.values) || Ace::AVATAR_COLORS.values.first
    tag.span ace.initials, class: "ace-avatar", style: "background-color: #{color}", aria: { hidden: true }
  end

  def ace_identity(ace)
    tag.span class: "ace-identity" do
      ace_avatar(ace) + tag.span {
        tag.span(ace.public_name, class: "ace-display-name") +
          (ace.handle ? tag.span(ace.handle, class: "ace-handle") : "")
      }
    end
  end

  def account_password_hint
    "At least #{@minimum_password_length} characters." if @minimum_password_length
  end
end
