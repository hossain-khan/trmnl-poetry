# frozen_string_literal: true

require 'json'

RSpec.describe 'Daily Poem' do
  let(:sample_data) do
    JSON.parse(File.read(File.expand_path('../assets/demo/sample-data.json', __dir__)))
  end

  let(:author_info_sample) do
    {
      'name' => 'Michael Drayton',
      'lifespan' => '1563–1631',
      'nationality' => 'English',
      'period' => 'English Renaissance',
      'themes' => %w[love devotion],
      'forms' => ['Sonnet sequence'],
      'poem_count' => 43,
      'summary' => 'Michael Drayton was an English poet of the Elizabethan era.'
    }
  end

  let(:gateway_sample) do
    raw = sample_data.first
    {
      'has_data' => true,
      'mode' => 'daily',
      'date' => '2026-12-18',
      'fallback_used' => false,
      'poem' => {
        'title' => raw['title'],
        'author' => raw['author'],
        'lines' => raw['lines'],
        'linecount' => raw['linecount'].to_i,
        'word_count' => raw['lines'].join(' ').split.size,
        'stanza_count' => 1,
        'stanzas' => [raw['lines']],
        'first_stanza' => raw['lines'],
        'longest_line_length' => raw['lines'].map(&:length).max
      },
      'author_info' => author_info_sample
    }
  end

  let(:mocks) do
    {
      'https://api.trmnl.us/poetry/v1/poem' => { json: gateway_sample }
    }
  end

  let(:custom_fields) do
    {
      'max_lines' => '14',
      'author' => '',
      'text_alignment' => 'center',
      'show_metadata' => 'true',
      'custom_title' => 'Daily Poem'
    }
  end

  it_behaves_like 'a publishable recipe'

  context 'with sample poem data' do
    %w[full half_horizontal half_vertical quadrant].each do |view|
      it "renders the #{view} view without overflow or problems" do
        screen = trmnl.render(view:, mocks:, custom_fields:)
        expect(screen).to have_text('Into these Loves who but for Passion looks,')
        expect(screen).to have_text('Michael Drayton')
        expect(screen).to have_no_overflow
        expect(screen).to have_no_problems
      end
    end

    it 'renders every view at large text scale without overflow' do
      %w[full half_horizontal half_vertical quadrant].each do |view|
        screen = trmnl.render(view:, text_scale: 'large', mocks:, custom_fields:)
        expect(screen.text).to include('Into these Loves who but for Passion looks,')
        expect(screen).to have_no_overflow
        expect(screen).to have_no_problems
      end
    end

    it 'keeps excerpt lines complete instead of clamping with ellipsis' do
      %w[half_horizontal half_vertical quadrant].each do |view|
        screen = trmnl.render(view:, mocks:, custom_fields:)
        expect(screen.text).to include('Into these Loves who but for Passion looks,')
        expect(screen.text).not_to include('…')
        expect(screen.text).not_to include('....')
      end
    end

    it 'hides line count metadata when show_metadata is disabled' do
      screen = trmnl.render(
        view: 'full',
        mocks:,
        custom_fields: custom_fields.merge('show_metadata' => 'false')
      )
      expect(screen).to have_text('Michael Drayton')
      expect(screen).not_to have_text('14 lines')
      expect(screen).to have_no_overflow
    end
  end

  context 'data variation scenarios' do
    scenarios = [
      {
        id: 'empty_404',
        label: 'PoetryDB 404 / no matching poem',
        payload: { 'status' => 404, 'reason' => 'Not found', 'data' => [] },
        fields: {},
        expected_text: 'NO MATCH'
      },
      {
        id: 'short_poem',
        label: 'Short 4-line poem (Emily Dickinson)',
        payload: {
          'status' => 200,
          'author_info' => {
            'name' => 'Emily Dickinson',
            'lifespan' => '1830–1886',
            'nationality' => 'American',
            'period' => '19th century',
            'themes' => %w[nature death faith]
          },
          'data' => [
            {
              'title' => 'A sloop of amber slips away',
              'author' => 'Emily Dickinson',
              'linecount' => '4',
              'lines' => [
                'A sloop of amber slips away',
                'Upon an ether sea,',
                'And wrecks in peace a purple tar,',
                'The son of ecstasy.'
              ]
            }
          ]
        },
        fields: {},
        expected_text: 'A sloop of amber slips away'
      },
      {
        id: 'sonnet_14',
        label: 'Classic 14-line sonnet',
        payload: {
          'status' => 200,
          'author_info' => {
            'name' => 'Michael Drayton',
            'lifespan' => '1563–1631',
            'nationality' => 'English',
            'period' => 'English Renaissance',
            'themes' => %w[love devotion poetry]
          },
          'data' => [
            {
              'title' => 'To the Reader of These Sonnets',
              'author' => 'Michael Drayton',
              'linecount' => '14',
              'lines' => [
                'Into these Loves who but for Passion looks,',
                'At this first sight here let him lay them by',
                'And seek elsewhere, in turning other books,',
                'Which better may his labor satisfy.',
                "No far-fetch'd sigh shall ever wound my breast,",
                'Love from mine eye a tear shall never wring,',
                "Nor in Ah me's my whining sonnets drest;",
                'A libertine, fantasticly I sing.',
                'My verse is the true image of my mind,',
                'Ever in motion, still desiring change,',
                "And as thus to variety inclin'd,",
                'So in all humours sportively I range.',
                'My Muse is rightly of the English strain,',
                'That cannot long one fashion entertain.'
              ]
            }
          ]
        },
        fields: {},
        expected_text: 'Into these Loves who but for Passion looks,'
      },
      {
        id: 'long_lines',
        label: 'Long poetic lines and long title',
        payload: {
          'status' => 200,
          'author_info' => {
            'name' => 'Walt Whitman',
            'lifespan' => '1819–1892',
            'nationality' => 'American',
            'period' => '19th century',
            'themes' => %w[nature science wonder]
          },
          'data' => [
            {
              'title' => 'Meditations Upon Solitude and the Quiet Turning of the Seasons',
              'author' => 'Walt Whitman',
              'linecount' => '6',
              'lines' => [
                'When I heard the learn’d astronomer, when the proofs, the figures, were ranged in columns before me,',
                'When I was shown the charts and diagrams, to add, divide, and measure them,',
                'When I sitting heard the astronomer where he lectured with much applause in the lecture-room,',
                'How soon unaccountable I became tired and sick,',
                'Till rising and gliding out I wander’d off by myself,',
                'In the mystical moist night-air, and from time to time, look’d up in perfect silence at the stars.'
              ]
            }
          ]
        },
        fields: {},
        expected_text: 'When I heard'
      },
      {
        id: 'twenty_lines',
        label: 'Twenty short lines (max_lines = 20)',
        payload: {
          'status' => 200,
          'author_info' => {
            'name' => 'A. Poet',
            'lifespan' => '1800–1880',
            'nationality' => 'English',
            'period' => '19th century',
            'themes' => %w[time memory hope]
          },
          'data' => [
            {
              'title' => 'Twenty Lines of Quiet Verse',
              'author' => 'A. Poet',
              'linecount' => '20',
              'lines' => [
                'One line of verse to fill the page,',
                'A second line to hold the light,',
                'A third to mark the turning age,',
                'A fourth to soften coming night.',
                'A fifth to name the morning star,',
                'A sixth to keep the river still,',
                'A seventh to carry voices far,',
                'An eighth to climb the quiet hill.',
                'A ninth to gather dust and rain,',
                'A tenth to measure time and tide,',
                'An eleventh to remember pain,',
                'A twelfth to lay the past aside.',
                'A thirteenth to forgive the cold,',
                'A fourteenth to begin again,',
                'A fifteenth to let go the old,',
                'A sixteenth to remember when.',
                'A seventeenth to hold the thread,',
                'An eighteenth to repair the seam,',
                'A nineteenth to look softly ahead,',
                'A twentieth to keep the dream.'
              ]
            }
          ]
        },
        fields: { 'max_lines' => '20' },
        expected_text: 'One line of verse to fill the page,'
      },
      {
        id: 'eight_lines_two_stanzas',
        label: 'Eight lines in two stanzas (max_lines = 8)',
        payload: {
          'status' => 200,
          'author_info' => {
            'name' => 'A. Poet',
            'lifespan' => '1800–1880',
            'nationality' => 'English',
            'period' => '19th century',
            'themes' => %w[time memory hope]
          },
          'data' => [
            {
              'title' => 'Eight Lines in Two Stanzas',
              'author' => 'A. Poet',
              'linecount' => '8',
              'lines' => [
                'First stanza line one,',
                'First stanza line two,',
                'First stanza line three,',
                'First stanza line four.',
                '',
                'Second stanza line one,',
                'Second stanza line two,',
                'Second stanza line three,',
                'Second stanza line four.'
              ]
            }
          ]
        },
        fields: { 'max_lines' => '8' },
        expected_text: 'First stanza line one,'
      },
      {
        id: 'no_author_info',
        label: 'Poem with no author biography',
        payload: {
          'has_data' => true,
          'mode' => 'daily',
          'fallback_used' => false,
          'poem' => {
            'title' => 'Orphaned Verse',
            'author' => 'A. Poet',
            'linecount' => 4,
            'word_count' => 20,
            'stanza_count' => 1,
            'longest_line_length' => 27,
            'lines' => [
              'A poem with no biography,',
              'Still finds its way to light,',
              'No lifespan and no period,',
              'Just lines to read at night.'
            ],
            'stanzas' => [[
              'A poem with no biography,',
              'Still finds its way to light,',
              'No lifespan and no period,',
              'Just lines to read at night.'
            ]],
            'first_stanza' => [
              'A poem with no biography,',
              'Still finds its way to light,',
              'No lifespan and no period,',
              'Just lines to read at night.'
            ]
          },
          'author_info' => nil
        },
        fields: {},
        expected_text: 'A poem with no biography,'
      },
      {
        id: 'unavailable_error',
        label: 'PoetryDB error / poem unavailable',
        payload: { 'status' => 500, 'reason' => 'PoetryDB unavailable' },
        fields: {},
        expected_text: 'Poem Unavailable'
      },
      {
        id: 'unbreakable_word',
        label: 'Unbreakable long token',
        payload: {
          'has_data' => true,
          'mode' => 'daily',
          'fallback_used' => false,
          'author_info' => {
            'name' => 'A. Poet',
            'lifespan' => '1800–1880',
            'nationality' => 'English',
            'period' => '19th century',
            'themes' => %w[language form]
          },
          'poem' => {
            'title' => 'An Unbreakable Word',
            'author' => 'A. Poet',
            'linecount' => 2,
            'word_count' => 4,
            'stanza_count' => 1,
            'longest_line_length' => 45,
            'lines' => [
              'Pneumonoultramic<wbr>roscopicsilicovo<wbr>lcanoconiosis',
              'ends the line.'
            ],
            'stanzas' => [[
              'Pneumonoultramic<wbr>roscopicsilicovo<wbr>lcanoconiosis',
              'ends the line.'
            ]],
            'first_stanza' => [
              'Pneumonoultramic<wbr>roscopicsilicovo<wbr>lcanoconiosis',
              'ends the line.'
            ]
          }
        },
        fields: {},
        expected_text: 'Pneumonoultramicroscopicsilicovolcanoconiosis'
      },
      {
        id: 'left_aligned',
        label: 'Left-aligned book-page verse',
        payload: {
          'status' => 200,
          'author_info' => {
            'name' => 'Emily Dickinson',
            'lifespan' => '1830–1886',
            'nationality' => 'American',
            'period' => '19th century',
            'themes' => %w[nature death faith]
          },
          'data' => [
            {
              'title' => 'A sloop of amber slips away',
              'author' => 'Emily Dickinson',
              'linecount' => '4',
              'lines' => [
                'A sloop of amber slips away',
                'Upon an ether sea,',
                'And wrecks in peace a purple tar,',
                'The son of ecstasy.'
              ]
            }
          ]
        },
        fields: { 'text_alignment' => 'left' },
        expected_text: 'A sloop of amber slips away'
      },
      {
        id: 'centered_toggled',
        label: 'Centered verse alignment with hidden metadata',
        payload: nil,
        fields: { 'text_alignment' => 'center', 'show_metadata' => 'false', 'custom_title' => '' },
        expected_text: 'Michael Drayton'
      }
    ]

    targets = %w[og_png og_bwry v2 frame amazon_kindle_2024]

    scenarios.each do |scenario|
      context "[#{scenario[:id]}] #{scenario[:label]}" do
        targets.each do |device|
          %w[landscape portrait].each do |orientation|
            %w[full half_horizontal half_vertical quadrant].each do |view|
              it "renders on #{device} (#{orientation}, #{view})" do
                vars = scenario[:payload] ? scenario[:payload] : gateway_sample
                render_opts = {
                  view:,
                  device:,
                  orientation:,
                  variables: vars,
                  custom_fields: custom_fields.merge(scenario[:fields])
                }
                render_opts[:palette] = 'color-6a' if device == 'frame'
                screen = trmnl.render(**render_opts)
                expect(screen.text.gsub(/\s+/, ' ')).to include(scenario[:expected_text])
                if scenario[:id] == 'short_poem'
                  expect(screen.text).to include('The son of ecstasy.')
                  expect(screen.text).not_to include('…')
                end
                if scenario[:id] == 'eight_lines_two_stanzas'
                  expect(screen.text).to include('First stanza line four.')
                  if %w[half_horizontal quadrant].include?(view)
                    expect(screen.text).to include('4 more lines')
                    expect(screen.text).not_to include('Second stanza line one,')
                  else
                    expect(screen.text).to include('Second stanza line three,')
                  end
                end
                if scenario[:id] == 'unavailable_error'
                  expect(screen.text).to include('UNAVAILABLE')
                end
                if scenario[:id] == 'twenty_lines' && view == 'full'
                  expect(screen.text).to include('A twentieth to keep the dream.')
                end
                expect(screen).to have_no_cut_text
                expect(screen).to have_no_overflow
                expect(screen).to have_no_problems
              end
            end
          end
        end
      end
    end
  end

  context 'large text scale matrix' do
    %w[og_png og_bwry v2 frame amazon_kindle_2024].each do |device|
      %w[landscape portrait].each do |orientation|
        %w[full half_horizontal half_vertical quadrant].each do |view|
          it "renders on #{device} (#{orientation}, #{view}) at large text scale" do
            render_opts = {
              view:,
              device:,
              orientation:,
              text_scale: 'large',
              variables: gateway_sample,
              custom_fields:
            }
            render_opts[:palette] = 'color-6a' if device == 'frame'
            screen = trmnl.render(**render_opts)
            expect(screen.text).to include('Into these Loves who but for Passion looks,')
            expect(screen).to have_no_cut_text
            expect(screen).to have_no_overflow
            expect(screen).to have_no_problems
          end
        end
      end
    end
  end
end
