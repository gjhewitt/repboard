desc "Add demo content without deleting existing records"
task({ demo_data: :environment }) do
  demo_password = "RepBoardDemo2026"

  demo_account = {
    email: "demo@repboard.com",
    display_name: "Jordan Ellis",
    bio: "Freelance Rails developer. I build MVPs for non-technical founders and clean up " \
         "Rails apps nobody wants to touch. Demo account - log in with demo@repboard.com / " \
         "#{demo_password} to explore the dashboard."
  }

  demo_client_account = {
    email: "client@repboard.com",
    display_name: "Casey Morgan",
    bio: "Demo client account - log in with client@repboard.com / #{demo_password} " \
         "to see the client side of RepBoard."
  }

  # Random passwords, created once. Nobody signs in as these.
  clients = [
    { email: "demo.client.1@repboard.com", name: "Erin Walsh",    bio: "Runs operations at a 12-person coffee roaster in Milwaukee." },
    { email: "demo.client.2@repboard.com", name: "Luis Ortega",   bio: "Founder of a two-person scheduling app for dog groomers." },
    { email: "demo.client.3@repboard.com", name: "Nadia Haddad",  bio: "Marketing lead at a regional credit union." },
    { email: "demo.client.4@repboard.com", name: "Ben Kowalski",  bio: "Owns a bike shop and an online parts store." },
    { email: "demo.client.5@repboard.com", name: "Grace Liu",     bio: "Product manager at a seed-stage fintech startup." }
  ]

  # Created once (stars and body are not enforced on re-runs).
  # Demo account: 5 reviews, stars 5/5/4/4/2, average 4.0. The 2-star is the disputed one.
  # Freelancer numbers match the existing demo.freelancer.N emails.
  reviews = [
    # --- demo@repboard.com (Jordan Ellis) ---
    { reviewer: "demo.client.2@repboard.com", reviewee: "demo@repboard.com", stars: 5,
      body: "Jordan built our booking MVP in six weeks and walked me through every pull request so I understood what I was paying for. Two months after launch we have had zero downtime." },
    { reviewer: "demo.client.5@repboard.com", reviewee: "demo@repboard.com", stars: 5,
      body: "We hired Jordan to upgrade a Rails 6 app to Rails 8. He wrote a plan, flagged the risky gems up front, and shipped it with the test suite green. Clear weekly updates the whole way." },
    { reviewer: "demo.client.1@repboard.com", reviewee: "demo@repboard.com", stars: 4,
      body: "Fixed the slow order export that had been timing out for months. It took a week longer than quoted, but he told us early and explained why." },
    { reviewer: "demo.client.4@repboard.com", reviewee: "demo@repboard.com", stars: 4,
      body: "Connected our parts inventory to Shopify. Solid work and good docs. I would have liked a few more check-ins during the first week." },
    { reviewer: "demo.client.3@repboard.com", reviewee: "demo@repboard.com", stars: 2, flag: :not_a_client,
      body: "Asked for a quote on a landing page and didn't hear back for four days. We went with another developer." },

    # --- demo.freelancer.1 (Maya Okonkwo, packaging designer) ---
    { reviewer: "demo.client.1@repboard.com", reviewee: "demo.freelancer.1@repboard.com", stars: 5,
      body: "Maya redesigned our coffee bags and wholesale orders went up the next quarter. She sent three directions and refined the one we picked without any fuss." },
    { reviewer: "client@repboard.com", reviewee: "demo.freelancer.1@repboard.com", stars: 4,
      body: "Great packaging concepts. The final files needed one round of fixes for the printer, which she turned around the same day." },

    # --- demo.freelancer.2 (Dev Ramachandran, full-stack developer) ---
    { reviewer: "demo.client.2@repboard.com", reviewee: "demo.freelancer.2@repboard.com", stars: 5,
      body: "Dev set up our Postgres backups and CI in a week. Calm, fast, and he left a README my co-founder could actually follow." },
    { reviewer: "demo.client.5@repboard.com", reviewee: "demo.freelancer.2@repboard.com", stars: 4,
      body: "Strong Rails work on our payments dashboard. His estimates ran a little optimistic, but he flagged it before it became a problem." },
    { reviewer: "client@repboard.com", reviewee: "demo.freelancer.2@repboard.com", stars: 5,
      body: "Dev took over a half-finished Rails app and had it deployed by Friday. He explained every change in plain English." },

    # --- demo.freelancer.3 (Priya Latham, technical writer) ---
    { reviewer: "demo.client.5@repboard.com", reviewee: "demo.freelancer.3@repboard.com", stars: 5,
      body: "Priya rewrote our API docs and support tickets about authentication dropped noticeably. She tested every code example herself." },

    # --- demo.freelancer.4 (Marcus Bell, video editor) ---
    { reviewer: "demo.client.4@repboard.com", reviewee: "demo.freelancer.4@repboard.com", stars: 4,
      body: "Marcus cut ten short videos from one afternoon of shop footage. Good pacing and captions. Turnaround was a bit slower than promised." },
    { reviewer: "demo.client.3@repboard.com", reviewee: "demo.freelancer.4@repboard.com", stars: 3,
      body: "The edits were fine, but we needed more revision rounds than expected to match our brand guidelines." },

    # --- demo.freelancer.5 (Sofia Reyes, SEO) ---
    { reviewer: "demo.client.4@repboard.com", reviewee: "demo.freelancer.5@repboard.com", stars: 5,
      body: "Sofia found that half our product pages were blocked from search. Organic traffic was up within two months. Practical advice, no jargon." },
    { reviewer: "demo.client.1@repboard.com", reviewee: "demo.freelancer.5@repboard.com", stars: 4,
      body: "Clear keyword plan and a monthly report we actually read. Results took a while, which she was upfront about from the start." },

    # --- demo.freelancer.6 (Tomás Vidal, photographer) ---
    { reviewer: "demo.client.1@repboard.com", reviewee: "demo.freelancer.6@repboard.com", stars: 5,
      body: "Tomás shot our new product line in one day and those photos still carry our website. Easy to work with and on time." },

    # --- demo.freelancer.7 (Hannah Weiss, illustrator) ---
    { reviewer: "demo.client.3@repboard.com", reviewee: "demo.freelancer.7@repboard.com", stars: 5,
      body: "Hannah illustrated our annual report and members kept bringing it up. She hit every deadline." },
    { reviewer: "client@repboard.com", reviewee: "demo.freelancer.7@repboard.com", stars: 4,
      body: "Lovely style and quick sketches. The final art came in two days after the date we agreed on." },

    # --- demo.freelancer.8 (Ken Arai, bookkeeper) ---
    { reviewer: "demo.client.2@repboard.com", reviewee: "demo.freelancer.8@repboard.com", stars: 5,
      body: "Ken cleaned up a year of messy books in three weeks and set up a monthly close I don't have to think about." },
    { reviewer: "demo.client.5@repboard.com", reviewee: "demo.freelancer.8@repboard.com", stars: 3,
      body: "Accurate work, but replies sometimes took a few days during month-end." }
  ]

  freelancers = [
    { name: "Maya Okonkwo",    bio: "Brand and packaging designer. Six years with independent food and beverage brands." },
    { name: "Dev Ramachandran", bio: "Full-stack developer. Rails and Postgres for early-stage startups, usually the first engineer in." },
    { name: "Priya Latham",    bio: "Technical writer. API documentation and developer guides for B2B software teams." },
    { name: "Marcus Bell",     bio: "Video editor. Short-form social cuts and documentary-style founder interviews." },
    { name: "Sofia Reyes",     bio: "SEO and content strategy. I help small e-commerce shops stop paying for traffic they could earn." },
    { name: "Tomás Vidal",     bio: "Commercial photographer. Product and interiors, based in Chicago, available for travel." },
    { name: "Hannah Weiss",    bio: "Illustrator. Editorial work for magazines and the occasional children's book." },
    { name: "Ken Arai",        bio: "Fractional bookkeeper. Monthly close and cleanup for agencies and solo consultants." }
  ]

  upsert_user = ->(email:, password: nil, **attrs) do
    user = User.find_or_initialize_by(email: email)
    user.assign_attributes(attrs)
    # Public demo logins: reset only if a visitor changed it. Others: random, set once.
    if password
      user.password = password unless user.valid_password?(password)
    elsif user.new_record?
      user.password = SecureRandom.hex(24)
    end
    user.save!
    user
  end

  users = {}

  users[demo_account[:email]] = upsert_user.(
    **demo_account,
    password: demo_password,
    reviewable: true,
    admin: false
  )

  users[demo_client_account[:email]] = upsert_user.(
    **demo_client_account,
    password: demo_password,
    reviewable: false,
    admin: false
  )

  clients.each do |c|
    users[c[:email]] = upsert_user.(
      email: c[:email],
      display_name: c[:name],
      bio: c[:bio],
      reviewable: false,
      admin: false
    )
  end

  freelancers.each_with_index do |f, i|
    email = "demo.freelancer.#{i + 1}@repboard.com"
    users[email] = upsert_user.(
      email: email,
      display_name: f[:name],
      bio: f[:bio],
      reviewable: true,
      admin: false
    )
  end

  reviews.each_with_index do |r, i|
    review = Review.find_or_create_by!(
      reviewer: users.fetch(r[:reviewer]),
      reviewee: users.fetch(r[:reviewee])
    ) do |new_review|
      new_review.stars = r[:stars]
      new_review.body = r[:body]
      # Spread over the last 6 months so the profile and dashboard chart look lived-in.
      new_review.created_at = (i % 6 + 1).months.ago
    end

    next unless r[:flag]

    # A withdrawn flag can't be re-flagged (Review#flaggable?), so warn instead of bypassing the model.
    if review.flaggable?
      unless review.flag(r[:flag])
        raise "Could not flag review #{review.id}: #{review.errors.full_messages.to_sentence}"
      end
    elsif !review.flagged?
      puts "Warning: review #{review.id} is #{review.status} and its flag was already used, so it can't be flagged again."
    end
  end

  demo = users.fetch(demo_account[:email])

  puts "Demo data ready:"
  puts "  Users:   #{User.count}"
  puts "  Clients: #{User.where(reviewable: false).count}"
  puts "  Reviews: #{Review.count} (#{Review.flagged.count} flagged)"
  puts "  #{demo.display_name} (/profile/#{demo.slug}): " \
       "#{demo.public_reviews.count} public reviews, average #{demo.average_rating}"
end
