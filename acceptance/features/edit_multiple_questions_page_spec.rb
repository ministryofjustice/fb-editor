require_relative '../spec_helper'

feature 'Edit multiple questions page' do
  let(:editor) { EditorApp.new }
  let(:service_name) { generate_service_name }
  let(:url) { 'hakuna-matata' }
  let(:page_heading) { 'Hakuna Matata' }
  let(:text_component_question) do
    'C-3P0 is fluent in how many languages?'
  end
  let(:textarea_component_question) do
    'How Did Maz Kanata End Up With Luke`s Lightsaber?'
  end
  let(:email_component_question) do
    'What is your email address?'
  end
  let(:address_component_question) do
    'What is your postal address?'
  end

  let(:radio_component_question) do
    'How old is Yoda when he dies?'
  end
  let(:radio_component_options) { ['900 years old'] }
  let(:checkboxes_component_question) do
    'Tell us what are the star wars movies called'
  end
  let(:checkboxes_component_options) do
    ['Prequels']
  end
  let(:content_component) do
    'You underestimate the power of the Dark Side.'
  end
  let(:optional_content) do
    I18n.t('default_text.content')
  end

  background do
    given_I_am_logged_in
    given_I_have_a_service_fixture(fixture: fixture)
  end

  context 'editing multiple questions page' do
    let(:fixture) { 'multiple_questions_page_fixture' }
    context 'with existing components' do
      let(:fixture) { 'multiple_questions_moving_fixture' }

      scenario 'adding and updating components' do
        and_I_edit_the_page(url: page_heading)
        then_the_save_button_should_be_disabled
        and_I_add_the_component(I18n.t('components.list.radios'))
        and_I_add_the_component(I18n.t('components.list.checkboxes'))
        and_I_add_the_component(I18n.t('components.list.address'))
        and_I_change_the_radio_component(
          radio_component_question,
          component: 4,
          options: radio_component_options
        )
        and_I_change_the_checkboxes_component(
          checkboxes_component_question,
          component: 5,
          options: checkboxes_component_options
        )
        and_I_change_the_address_component(address_component_question, component: 6)
        then_I_should_be_warned_when_leaving_page
        when_I_save_my_changes
        then_the_components_should_be_in_order(
          [
            text_component_question,
            textarea_component_question,
            email_component_question,
            'editable_content',
            radio_component_question,
            checkboxes_component_question,
            address_component_question
          ]
        )
      end

      scenario 'deleting a text component' do
        and_I_edit_the_page(url: page_heading)
        when_I_want_to_select_component_properties('h2', text_component_question)
        and_I_want_to_delete_a_component(text_component_question)
        when_I_save_my_changes
        and_the_component_is_deleted(text_component_question, remaining: 2)
      end

      scenario 'deleting an email component' do
        and_I_edit_the_page(url: page_heading)
        when_I_want_to_select_component_properties('h2', email_component_question)
        and_I_want_to_delete_a_component(email_component_question)
        when_I_save_my_changes
        and_the_component_is_deleted(email_component_question, remaining: 2)
      end
    end

    scenario 'deleting content components' do
      and_I_edit_the_page(url: page_heading)
      then_I_add_a_content_component(
        content: content_component
      )
      when_I_save_my_changes
      then_I_should_see_my_content(content_component)

      when_I_want_to_select_component_properties('[data-element="editable-content-output"]', content_component)
      and_I_want_to_delete_a_content_component
      when_I_save_my_changes
      then_I_should_not_see_my_content(content_component)
    end

    context 'moving components' do
      let(:fixture) { 'multiple_questions_moving_fixture' }
      let(:move_page_question_titles) do
        [
          text_component_question,
          textarea_component_question,
          email_component_question,
          'editable_content'
        ]
      end
      let(:move_page_question_titles_reordered) do
        [
          textarea_component_question,
          text_component_question,
          'editable_content',
          email_component_question
        ]
      end

      scenario 'moving_components' do
        and_I_edit_the_page(url: page_heading)

        then_the_components_should_be_in_order(move_page_question_titles)
        then_the_first_component_should_not_have_an_up_button
        then_the_middle_components_should_have_up_and_down_buttons
        then_the_last_component_should_not_have_a_down_button

        editor.components_container.within do |container|
          when_I_move_a_component_down(container.first_component)
          when_I_move_a_component_up(container.last_component)
        end

        then_the_save_button_should_be_enabled
        then_the_components_should_be_in_order(move_page_question_titles_reordered)

        when_I_save_my_changes
        then_the_components_should_be_in_order(move_page_question_titles_reordered)

        and_I_return_to_flow_page
        preview_page = when_I_preview_the_page(page_heading)

        within_window(preview_page) do
          then_the_components_should_be_in_order(move_page_question_titles_reordered)
        end
      end
    end
  end

  context 'a form with branches' do
    let(:fixture) { 'two_branching_points_fixture' }

    scenario 'deleting a component not used for branching' do
      and_I_edit_the_page(url: 'Page g')
      when_I_want_to_select_component_properties('h2', 'Question 1')
      and_I_want_to_delete_a_component('Question 1')
      and_the_component_is_deleted('Question 1', remaining: 1)
    end

    scenario 'deleting a component used for branching' do
      and_I_edit_the_page(url: 'Page g')
      when_I_want_to_select_component_properties('h2', 'Question 2')
      and_I_want_to_delete_a_branching_component('Question 2')
      and_the_component_is_not_deleted('Question 2', remaining: 2)
    end
  end

  def when_I_save_my_changes
    # click outside of fields that will make save button re-enable
    editor.service_name.click
    then_the_save_button_should_be_enabled
    editor.save_page_button.click
    then_the_save_button_should_be_disabled
  end


  def then_I_add_a_content_component(content:)
    and_I_add_a_component
    and_I_add_a_content_area
    editor.service_name.click
    expect(editor.first_component.find('[data-element="editable-content-output"]', visible: :all).text).to eq(optional_content)
    when_I_change_editable_content(editor.first_component, content: content)
  end

  def and_the_component_is_deleted(question, remaining:)
    expect(page).to_not have_selector('h2', text: question)
    expect(page).to have_selector('.Question', count: remaining)
  end

  def and_the_component_is_not_deleted(question, remaining: )
    expect(page).to have_selector('h2', text: question)
    expect(page).to have_selector('.Question', count: remaining)
  end

  def then_the_components_should_be_in_order(titles)
    expect(editor.components_container.component_titles).to eq titles
  end
  

  def then_the_first_component_should_not_have_an_up_button
    editor.components_container.within do |container|
      container.first_component.activate
      expect(container.first_component).to have_down_button
      expect(container.first_component).to_not have_up_button
    end
  end

  def then_the_middle_components_should_have_up_and_down_buttons
    editor.components_container.within do |container|
      container.components.each_with_index do |component, index|
        next if index == 0
        next if index == container.components.length - 1

        component.activate
        expect(component).to have_down_button
        expect(component).to have_up_button
      end
    end
  end

  def then_the_last_component_should_not_have_a_down_button
    editor.components_container.within do |container|
      container.last_component.activate
      expect(container.last_component).to_not have_down_button
      expect(container.last_component).to have_up_button
    end
  end

  def when_I_move_a_component_up(component)
    component.activate
    component.up_button.click
  end

  def when_I_move_a_component_down(component)
    component.activate
    component.down_button.click
  end
end
