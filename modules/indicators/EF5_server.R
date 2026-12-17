#### [ EF5 - 'Did Not Attend' appointments - Server ] ----

## Two graphs:
## HB trend graph - user can select multiple health boards to compare a single measure
## HB measures graph - user can select one health board to compare both 'number of' measures
## - % measure is included in the data table under graph

### [ EF5 Graph 1 - Health Board Trends ] ----
## Health Board selector ---- (multiple)
output$EF5_trendPlot_hbName_output <- renderUI({
  create_hb_picker(
    input_id = "EF5_trendPlot_hbName",
    choices = EF5_data$hb_name,
    selected = "NHS Ayrshire & Arran")
})

output$EF5_trendPlot_hbName_output <- renderUI({
   shinyWidgets::pickerInput(
      "EF5_trendPlot_hbName",
      label = "Select NHS health board(s) (Maximum 4):",
      choices = sort_hb_names(unique(EF5_data$hb_name)),
      multiple = TRUE,
      options = list("max-options" = 4,
                     `selected-text-format` = "count > 1"),
      # No Scotland data on this one
      selected = "NHS Ayrshire & Arran"
      )
})

## Measure selector ---- (single)
output$EF5_trendPlot_measure_ouput <- renderUI({
  shinyWidgets::pickerInput(
    "EF5_trendPlot_measure",
    label = "Select measure to visualise:",
    choices = EF5_trend_measures,
    selected = "Percentage 'Did Not Attend' appointments"
    )
})

## Graph 1 title ----
output$EF5_trendPlot_selected_measure <- renderUI({
  req(input$EF5_trendPlot_measure)
  paste0(input$EF5_trendPlot_measure, " for mental health based community 
         appointments, by quarter, in selected health board(s)")
})

## Graph Data Reactive ---- 
# to create graph data based on HB selection
EF5_trendPlot_data <- reactive({
   EF5_data %>%
      filter(hb_name %in% input$EF5_trendPlot_hbName
             & measure %in% input$EF5_trendPlot_measure)
})


### Create the EF5 line chart ----
output$EF5_trendPlot <- renderPlotly({
  create_trend_plot(
    data = EF5_trendPlot_data(),
    x_column = "year_months",
    y_column = "value",
    group_column = "hb_name",
    x_axis_title = "Quarter",
    y_axis_title = "Percentage of 'Did Not Attend' appointments",
    tooltip_columns = c(
      "Quarter" = "year_months",
      "Health board" = "hb_name",
      setNames("value", input$EF5_trendPlot_measure)
    ),
    tooltip_suffix = c("", 
                       "",  
                       # add comma if no of apps or total no of apps
                       ifelse(
      input$EF5_trendPlot_measure %in% c(
        "Number of 'Did Not Attend' appointments",
        "Total number of appointments"
      ),
      "comma",
      ""
    ))
  )
})


### Table below graph ----
output$EF5_trendPlot_table <- renderDataTable({
   datatable(EF5_trendPlot_data()%>% 
                # Add "NA" as a value to table on dashboard:
             #  mutate(across(value, ~replace(., is.na(.), "NA"))),
             
             mutate(value = case_when((input$EF5_trendPlot_measure == "Percentage 'Did Not Attend' appointments"
                                       & is.na(value)) ~ "NA",
                                      (input$EF5_trendPlot_measure == "Percentage 'Did Not Attend' appointments"
                                       & !is.na(value)) ~ paste0(value, " %"), 
                                      .default = formatC(value,
                                                         format = "f",
                                                         digits = 0, # digits after decimal point
                                                         big.mark =","))),
             
             
             style = 'bootstrap',
             class = 'table-bordered table-condensed',
             rownames = FALSE,
             options = list(pageLength = 16, autoWidth = FALSE, dom = 'tip', 
                            # Right align numeric columns - it's column 4 but use 3 as rownames = FALSE
                            columnDefs = list(list(className = 'dt-right', targets = 3))), 
             colnames = c("Health Board",
                          "Quarter",
                          "Measure",
                          "Value")
             )
})

# Create download button that allows users to download tables in .csv format.
output$EF5_trendPlot_table_download <- downloadHandler(
   filename = 'EF5 - Did not attend appointments.csv',
   content = function(file) {
      write.table(EF5_trendPlot_data(),
                  file,
                  #Remove row numbers as the .csv file already has row numbers.
                  row.names = FALSE,
                  col.names = c("Health Board",
                                "Quarter",
                                "Measure",
                                "Value"),
                  sep = ",")
      })


### [ EF5 Graph 2 - Health Board Measures ] ----
## Health Board selector ---- (single)
output$EF5_measurePlot_hbName_output <- renderUI({
  shinyWidgets::pickerInput(
    "EF5_measurePlot_hbName",
    label = "Select NHS Health Board:",
    choices = sort_hb_names(unique(EF5_data$hb_name)),
    # No Scotland data on this one
    selected = "NHS Ayrshire & Arran")
})

## Graph 2 title ----
output$EF5_measurePlot_selected_hb <- renderUI({
  req(input$EF5_measurePlot_hbName)
  paste0("Number of 'Did Not Attend' appointments Vs Total number of appointments ", 
         "for mental health based community appointments, by quarter, in ",
         input$EF5_measurePlot_hbName)
})


## Graph measure Data Reactive ----
# to create graph data based on HB selection
EF5_measurePlot_data <- reactive({
  EF5_measure_data %>%
    filter(hb_name %in% input$EF5_measurePlot_hbName) %>%
      # For adding "NA" annotation to graph: 
      mutate(graph_value_DNA = if_else(is.na(DNA_appointments), 
                                   0, DNA_appointments), 
             graph_value_label_DNA = if_else(is.na(DNA_appointments), 
                                         0, DNA_appointments), 
             graph_value_appointments = if_else(is.na(total_appointments), 
                                       0, total_appointments), 
             graph_value_label_appointments = if_else(is.na(total_appointments), 
                                             0, total_appointments))
})


# ## Create the EF5 bar chart ----
output$EF5_measurePlot <- renderPlotly({
  
  data <- EF5_measurePlot_data() %>%
    tidyr::pivot_longer(
      cols = c(graph_value_DNA, graph_value_appointments),
      names_to = "measure",
      values_to = "appointments"
    ) %>%
    mutate(
      measure = factor(
        measure,
        levels = c(
          "graph_value_DNA",
          "graph_value_appointments"
        ),
        labels = c(
          "Number of 'Did Not Attend' appointments",
          "Total number of appointments"
        )
      )
    )
  
  # Add tooltip options using function
  data$tooltip <- paste0(
    create_tooltips(
      data,
      tooltip_columns = c(
        "Health board" = "hb_name",
        "Quarter" = "year_months"
      ),
      tooltip_suffix = c("", "")
    ),
    "<br>", data$measure, ": ",
    scales::comma(data$appointments)
  )
  
  create_bar_plot(
    data = data,
    x_column = "year_months",
    y_column = "appointments",
    orientation = "v",
    x_axis_title = "Quarter",
    y_axis_title = "Number of Appointments",
    group_column = "measure"
  )  %>%
    plotly::layout(
      barmode = "group",
      xaxis = list(
        title = "Quarter",
        tickangle = -45,
        automargin = TRUE
      ))
})


### Table below EF5 HB measure graph ----
# Table data output
output$EF5_measurePlot_table <- renderDataTable({
  datatable(EF5_measurePlot_data()%>% 
               # Remove columns used for adding NA annotations to graph: 
               select(!c("graph_value_DNA", "graph_value_label_DNA", 
                         "graph_value_appointments", "graph_value_label_appointments")) %>% 
              # Add commas to large numbers but keep "NA" as a visible value on dashboard:
              mutate(DNA_appointments = if_else(is.na(DNA_appointments), 
                                           "NA", 
                                           formatC(DNA_appointments,
                                                   format = "f", digits = 0, # digits after decimal point
                                                   big.mark =",")),
                     total_appointments = if_else(is.na(total_appointments),
                                                  "NA", 
                                                  formatC(total_appointments,
                                                          format = "f", digits = 0, # digits after decimal point
                                                          big.mark =",")),
                     `Percentage 'Did Not Attend' appointments` = if_else(is.na(`Percentage 'Did Not Attend' appointments`),
                                                                          "NA",
                                                                          paste0(`Percentage 'Did Not Attend' appointments`, " %"))),
            style = 'bootstrap',
            class = 'table-bordered table-condensed',
            rownames = FALSE,
            options = list(pageLength = 16, autoWidth = FALSE, dom = 'tip', 
                           # Right align numeric columns - it's columns 3:5 but use 2:4 as rownames = FALSE
                           columnDefs = list(list(className = 'dt-right', targets = 2:4))), 
            
            colnames = c("Health Board",
                         "Quarter",
                         "'Did Not Attend' Appointments",
                         "Total Appointments",
                         "Percentage 'Did Not Attend' Appointments")
            )
})

# Create download button that allows users to download tables in .csv format.
output$EF5_measurePlot_table_download <- downloadHandler(
  filename = 'EF5 - Did not attend - health board measures.csv',
  content = function(file) {
    write.table(EF5_measurePlot_data()%>% 
                   # Remove columns used for adding NA annotations to graph: 
                   select(!c("graph_value_DNA", "graph_value_label_DNA", 
                             "graph_value_appointments", "graph_value_label_appointments")),
                file,
                #Remove row numbers as the .csv file already has row numbers.
                row.names = FALSE,
                col.names = c("Health Board",
                              "Quarter",
                              "'Did Not Attend' Appointments",
                              "Total Appointments",
                              "Percentage 'Did Not Attend' Appointments"),
                sep = ",")
  })