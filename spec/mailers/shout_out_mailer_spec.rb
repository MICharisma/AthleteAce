require "rails_helper"

RSpec.describe ShoutOutMailer do
  let(:ace) { create(:ace) }
  let(:target) { create(:player) }
  let(:paid_post) do
    buy_credit(ace)
    submit_credit(ace: ace, target: target, bid: 325)
  end
  # The app only accepts funded bids, so model the engine's free-post mode by zeroing the bid.
  let(:free_post) { paid_post.tap { |post| allow(post).to receive(:bid_cents).and_return(0) } }

  def bodies(mail)
    [ mail.html_part.body.decoded, mail.text_part.body.decoded ]
  end

  describe "#approved" do
    it "tells the author a paid post is live and its bid was spent" do
      mail = described_class.approved(paid_post)
      expect(mail.to).to eq([ ace.email ])
      expect(mail.subject).to include(paid_post.target_name, "live")
      bodies(mail).each do |body|
        expect(body).to include(paid_post.target_name, "now live on Feed", "$3.25 bid has been spent", "http://example.com/shout_outs/#{paid_post.id}")
      end
    end

    it "omits bid wording for a free post" do
      bodies(described_class.approved(free_post)).each do |body|
        expect(body).to include("now live on Feed")
        expect(body).not_to include("bid has been spent")
      end
    end
  end

  describe "#rejected" do
    it "explains the full bid returned to the wallet and includes a sanitized reason" do
      mail = described_class.rejected(paid_post, reason: "<b>Off topic</b>")
      bodies(mail).each do |body|
        expect(body).to include("declined during review", "Reviewer note: Off topic", "full $3.25 bid was returned",
          "http://example.com/shout_outs/#{paid_post.id}", "http://example.com/wallet")
        expect(body).not_to include("<b>")
      end
    end

    it "omits the note without a reason and the wallet text for a free post" do
      bodies(described_class.rejected(free_post)).each do |body|
        expect(body).to include("declined during review")
        expect(body).not_to include("Reviewer note", "returned to your AthleteAce credit wallet", "/wallet")
      end
    end
  end

  describe "#hidden" do
    it "explains the bid and boosts were returned and includes the reason" do
      mail = described_class.hidden(paid_post, reason: "Policy violation")
      expect(mail.subject).to include("removed from Feed")
      bodies(mail).each do |body|
        expect(body).to include("removed from Feed", "Reviewer note: Policy violation", "full $3.25 bid, and any boosts",
          "http://example.com/shout_outs/#{paid_post.id}", "http://example.com/wallet")
      end
    end

    it "omits the note and wallet text for a free post without a reason" do
      bodies(described_class.hidden(free_post)).each do |body|
        expect(body).not_to include("Reviewer note", "/wallet")
      end
    end
  end

  it "does not deliver when the author has no email" do
    paid_post.created_by.update_columns(email: "")
    expect(described_class.approved(paid_post).message).to be_a(ActionMailer::Base::NullMail)
  end
end
