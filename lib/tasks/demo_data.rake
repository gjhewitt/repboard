desc "Add demo content without deleting existing records"
task({ demo_data: :environment }) do
  demo_password = "RepBoardDemo2026"

  demo_account = {
    email: "demo@repboard.com",
    display_name: "Jordan Ellis",
    slug: User::DEMO_PROFILE_SLUG,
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

  # Demo reviews are the task's content, like bios: stars and body are enforced on every run.
  # created_at is set once. Demo account: 5 reviews, stars 5/5/4/4/2, average 4.0.
  # Freelancer numbers match the existing demo.freelancer.N emails.
  reviews = [
    # --- demo@repboard.com (Jordan Ellis) --- unchanged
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

    # --- demo.freelancer.1 (Maya Okonkwo, frontend) ---
    { reviewer: "demo.client.1@repboard.com", reviewee: "demo.freelancer.1@repboard.com", stars: 5,
      body: "Maya rebuilt our wholesale ordering page so it works on a phone. Orders from cafes went up the next quarter, and she fixed every accessibility issue our audit found." },
    { reviewer: "client@repboard.com", reviewee: "demo.freelancer.1@repboard.com", stars: 4,
      body: "Clean, fast frontend work. A couple of layout bugs showed up in Safari after launch, which she fixed the same day." },

    # --- demo.freelancer.2 (Dev Ramachandran, full-stack Rails) --- unchanged
    { reviewer: "demo.client.2@repboard.com", reviewee: "demo.freelancer.2@repboard.com", stars: 5,
      body: "Dev set up our Postgres backups and CI in a week. Calm, fast, and he left a README my co-founder could actually follow." },
    { reviewer: "demo.client.5@repboard.com", reviewee: "demo.freelancer.2@repboard.com", stars: 4,
      body: "Strong Rails work on our payments dashboard. His estimates ran a little optimistic, but he flagged it before it became a problem." },
    { reviewer: "client@repboard.com", reviewee: "demo.freelancer.2@repboard.com", stars: 5,
      body: "Dev took over a half-finished Rails app and had it deployed by Friday. He explained every change in plain English." },

    # --- demo.freelancer.3 (Priya Latham, backend/APIs) ---
    { reviewer: "demo.client.5@repboard.com", reviewee: "demo.freelancer.3@repboard.com", stars: 5,
      body: "Priya built the partner API for our payments product and wrote docs good enough that two partners integrated without a single call with us." },

    # --- demo.freelancer.4 (Marcus Bell, mobile) ---
    { reviewer: "demo.client.4@repboard.com", reviewee: "demo.freelancer.4@repboard.com", stars: 4,
      body: "Marcus shipped our parts-lookup app on iOS and Android from one codebase. Solid work, though App Store review took a week longer than he estimated." },
    { reviewer: "demo.client.3@repboard.com", reviewee: "demo.freelancer.4@repboard.com", stars: 3,
      body: "The app works, but we went through more rounds than expected to match our brand guidelines, and a few screens still feel slow." },

    # --- demo.freelancer.5 (Sofia Reyes, Shopify) ---
    { reviewer: "demo.client.4@repboard.com", reviewee: "demo.freelancer.5@repboard.com", stars: 5,
      body: "Sofia cut our Shopify store's load time in half and found a checkout bug that had been costing us orders. Practical advice, no jargon." },
    { reviewer: "demo.client.1@repboard.com", reviewee: "demo.freelancer.5@repboard.com", stars: 4,
      body: "Built a custom subscription feature into our Shopify theme. It works well. It took a few weeks longer than planned, which she was upfront about." },

    # --- demo.freelancer.6 (Tomás Vidal, WordPress) ---
    { reviewer: "demo.client.1@repboard.com", reviewee: "demo.freelancer.6@repboard.com", stars: 5,
      body: "Tomás moved our old WordPress site to a faster setup over one weekend with no downtime. Easy to work with and on time." },

    # --- demo.freelancer.7 (Hannah Weiss, Python automation) ---
    { reviewer: "demo.client.3@repboard.com", reviewee: "demo.freelancer.7@repboard.com", stars: 5,
      body: "Hannah automated our monthly member report. What took two people three days is now a script that runs overnight." },
    { reviewer: "client@repboard.com", reviewee: "demo.freelancer.7@repboard.com", stars: 4,
      body: "Useful Python scripts that connected our CRM to our spreadsheets. The final handoff came two days after the date we agreed on." },

    # --- demo.freelancer.8 (Ken Arai, DevOps) ---
    { reviewer: "demo.client.2@repboard.com", reviewee: "demo.freelancer.8@repboard.com", stars: 5,
      body: "Ken moved us off a fragile hosting setup onto AWS with real CI and backups, and documented all of it. I sleep better." },
    { reviewer: "demo.client.5@repboard.com", reviewee: "demo.freelancer.8@repboard.com", stars: 3,
      body: "Careful infrastructure work, but replies sometimes took a few days during our launch week." }
  ]

  freelancers = [
    { name: "Maya Okonkwo",     bio: "Frontend developer. Hotwire and React interfaces that work on a phone and pass an accessibility audit." },
    { name: "Dev Ramachandran", bio: "Full-stack developer. Rails and Postgres for early-stage startups, usually the first engineer in." },
    { name: "Priya Latham",     bio: "Backend developer. APIs for B2B software teams, with docs your partners can actually integrate from." },
    { name: "Marcus Bell",      bio: "Mobile developer. iOS and Android apps from one React Native codebase for small businesses." },
    { name: "Sofia Reyes",      bio: "Shopify developer. Custom themes, store speed fixes, and apps for small e-commerce shops." },
    { name: "Tomás Vidal",      bio: "WordPress developer in Chicago. Migrations, speed fixes, and sites your team can update without calling me." },
    { name: "Hannah Weiss",     bio: "Python developer. Scripts and small tools that automate the reports and data entry eating your team's week." },
    { name: "Ken Arai",         bio: "DevOps freelancer. Hosting moves, CI/CD, and backups for small teams without an ops person." }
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
    review = Review.find_or_initialize_by(
      reviewer: users.fetch(r[:reviewer]),
      reviewee: users.fetch(r[:reviewee])
    )
    # Spread over the last 6 months so the profile and dashboard chart look lived-in. Set once.
    review.created_at = (i % 6 + 1).months.ago if review.new_record?
    review.assign_attributes(stars: r[:stars], body: r[:body])
    review.save!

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

  # The profile shows when a freelancer joined, so a demo one can't be newer than their
  # oldest reference. `users` only holds this task's accounts, so real ones are safe.
  users.values.select(&:demo_freelancer?).each do |freelancer|
    oldest_reference = freelancer.reviews_received.minimum(:created_at)
    freelancer.update!(created_at: oldest_reference - 1.month) if freelancer.created_at > oldest_reference
  end

  demo = users.fetch(demo_account[:email])

  puts "Demo data ready:"
  puts "  Users:   #{User.count}"
  puts "  Clients: #{User.where(reviewable: false).count}"
  puts "  Reviews: #{Review.count} (#{Review.flagged.count} flagged)"
  puts "  #{demo.display_name} (/profile/#{demo.slug}): " \
       "#{demo.public_reviews.count} public reviews, average #{demo.average_rating}"
end
