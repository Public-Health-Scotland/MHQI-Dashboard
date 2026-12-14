## [ S1 PLOT 1 - Suicide rate per 100,000 population ] ----

## Shared geography type picker ----
output$S1_plot1_areaType_output <- renderUI({
  
  shinyWidgets::pickerInput(
    "S1_plot_areaType",
    label = "Select type of geography:",
    choices = "Health board",
    selected = "Health board"
  )
  
})

output$S1_plot1_areaName_output <- renderUI({
  
  shinyWidgets::pickerInput(
    "S1_plot_areaName",
    label = "Select area:",
    choices = "NHS Scotland",
    selected = "NHS Scotland"
  )
  
})

## Graph 1 title ----
output$S1_plot1_title <- renderUI({
    
    # Measures section
    req(input$S1_plot_areaName)
    
    paste0("Crude rate (per 100,000) of death by probable suicide by calendar year in ",
           input$S1_plot_areaName, " (Scottish residents aged 5+ only):")
    
    
})

## Selecting appropriate data for graph 1 ----
S1_plot1_Data <- reactive({
    S1_data %>%
        select(year,
               area_type,
               area_name,
               suicide_rate) %>%
     filter(
       area_type == input$S1_plot_areaType,
       area_name == input$S1_plot_areaName
     )
})


# Create the crude rate line chart ----
## Create Plotly graph ----
output$S1_plot1 <- renderPlotly({
  create_trend_plot(
    data = S1_plot1_Data(),
    x_column = "year",
    y_column = "suicide_rate",
    group_column = "area_name",
    x_axis_title = "Calendar year",
    y_axis_title = "Crude rate (per 100,000)",
    tooltip_columns = c(
      "Calendar year" = "year",
      "Area of residence" = "area_name",
      "Suicide rate" = "suicide_rate"),
    tooltip_suffix = c("", "", ""))
})


## Graph 1 Table ----
# Year, area_type, area_name, crude rate per 100,000
output$S1_1_table <- renderDataTable({
    datatable(S1_plot1_Data() %>%
                  # Add commas to large numbers but keep "NA" as a visible value on dashboard:
                  mutate(suicide_rate = if_else(is.na(suicide_rate),
                                                "NA",
                                                formatC(suicide_rate,
                                                        format = "f",
                                                        digits = 1, # digits after decimal point
                                                        big.mark =","))),
              style = 'bootstrap',
              class = 'table-bordered table-condensed',
              rownames = FALSE,
              options = list(pageLength = 16, autoWidth = FALSE, dom = 'tip',
                             # Right align numeric columns - it's column 4 but use 3 as rownames = FALSE
                             columnDefs = list(list(className = 'dt-right', targets = 3))),
              colnames = c("Calendar year",
                           "Area type",
                           "Area name",
                           "Crude suicide rate (per 100,000 population)")
    )
})


# Create download buttons that allows users to the download tables in .csv format.
output$S1_1_table_download <- downloadHandler(
    filename = 'S1 - Suicide rate per 100,000 population trends.csv',
    content = function(file) {
        write.table(
            S1_plot1_Data(),
            file,
            #Remove row numbers as the .csv file already has row numbers.
            row.names = FALSE,
            col.names = c("Calendar year",
                          "Area type",
                          "Area name",
                          "Crude suicide rate (per 100,000)"),
            sep = ",")
    }
)


### [ S1 PLOT 2 - Number of total deaths vs number of deaths by probable suicide ] ----
output$S1_plot2_areaType_output <- renderUI({
  shinyWidgets::pickerInput(
    "S1_plot_areaType",
    label = "Select type of geography:",
    choices = "Health board",
    selected = "Health board"
  )
  
})

output$S1_plot2_areaName_output <- renderUI({
  shinyWidgets::pickerInput(
    "S1_plot_areaName",
    label = "Select area:",
    choices = "NHS Scotland",
    selected = "NHS Scotland"
  )
  
})

## Graph 2 title ----
output$S1_plot2_title <- renderUI({
    # Measures section
    req(input$S1_plot_areaName)
    paste0("Count of all deaths and deaths by probable suicide in ",
           input$S1_plot_areaName, " by calendar year:")
})

## Selecting appropriate data for graph 2 ----
S1_plot2_selectedData <- reactive({
    S1_data %>%
        select(year,
               area_type,
               area_name,
               all_deaths,
               probable_suicide_deaths) %>%
    filter(
      area_type == input$S1_plot_areaType,
      area_name == input$S1_plot_areaName
    )
})


# Create the combined deaths and probable suicides bar chart ----
### Create plotly graph ----
output$S1_plot2 <- renderPlotly({
  data <- S1_plot2_selectedData() %>%
    mutate(
      percentage = round(
        100 * probable_suicide_deaths / all_deaths, 1
      )
    ) %>%
    tidyr::pivot_longer(
      cols = c(all_deaths, probable_suicide_deaths),
      names_to = "death_type",
      values_to = "deaths"
    ) %>%
    mutate(
      death_type = factor(
        death_type,
        levels = c("all_deaths", "probable_suicide_deaths"),
        labels = c("All deaths", "Deaths by probable suicide")
      )
    )
  # add tooltip options using function
  data$tooltip <- paste0(
    create_tooltips(
      data,
      tooltip_columns = c(
        "Calendar year" = "year",
        "Area of residence" = "area_name"
      ),
      tooltip_suffix = c("", "")
    ),
    
    "<br>", data$death_type, ": ",
    scales::comma(data$deaths),
    
    # add percentage for probable suicides only
    if_else(
      data$death_type == "Deaths by probable suicide",
      paste0(
        "<br>Percentage of all deaths: ",
        data$percentage, "%"
      ),
      ""
    ))
  create_bar_plot(
    data = data,
    x_column = "year",
    y_column = "deaths",
    orientation = "v",
    x_axis_title = "Calendar year",
    y_axis_title = "Count of deaths",
    group_column = "death_type"
  )
})

### Tables below graphs ----
# Year, area_type, area_name, count of all deaths, count of probable suicides
output$S1_2_table <- renderDataTable({
    datatable(
        S1_plot2_selectedData() %>%
            # Add commas to large numbers but keep "NA" as a visible value on dashboard:
            mutate(all_deaths = if_else(is.na(all_deaths), 
                                        "NA", 
                                        formatC(all_deaths,
                                                format = "f",
                                                digits = 0, # digits after decimal point
                                                big.mark =",")),
                   probable_suicide_deaths = if_else(is.na(probable_suicide_deaths),
                                                     "NA", 
                                                     formatC(probable_suicide_deaths,
                                                             format = "f",
                                                             digits = 0, # digits after decimal point
                                                             big.mark =","))),
        style = 'bootstrap',
        class = 'table-bordered table-condensed',
        rownames = FALSE,
        options = list(pageLength = 16, autoWidth = FALSE, dom = 'tip', 
                       # Right align numeric columns - it's columns 4:5 but use 3:4 as rownames = FALSE
                       columnDefs = list(list(className = 'dt-right', targets = 3:4))), 
        colnames = c("Calendar year",
                     "Area type",
                     "Area name",
                     "Count of all deaths",
                     "Count of deaths by probable suicide")
    )
})

# Download button 
output$S1_2_table_download <- downloadHandler(
    filename = "S1 - Count of deaths and probable suicides by calendar year.csv",
    content = function(file) {
        write.table(
            S1_plot2_selectedData(),
            file,
            #Remove row numbers as the .csv file already has row numbers.
            row.names = FALSE,
            col.names = c("Calendar year",
                         "Area type",
                         "Area name",
                         "Count of all deaths",
                         "Count of deaths by probable suicide"),
            sep = ",")
    }
)