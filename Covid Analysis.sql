-- Just loading these 2 tables into our query to check that everything is ok
SELECT * FROM portfolio_project.coviddeaths
ORDER BY 3,4;

SELECT * FROM portfolio_project.covidvaccinations
ORDER BY 3,4;

-- Loading in not all but only those columns that we deem useful
SELECT location, date, total_cases, new_cases, total_deaths, population
FROM portfolio_project.coviddeaths
ORDER BY 1,2;

-- Finding in which places how many people got infected vs those who died to get the likelihood of an infected person dying
SELECT location, date, total_cases, total_deaths, (total_deaths/total_cases)*100 death_percentage
FROM portfolio_project.coviddeaths
WHERE location LIKE "%stan%"
ORDER BY 1,2;

-- Total infected vs Total population so chance of getting the covid also population first since it will help with visualization later
SELECT location, date, population, total_cases, (total_cases/population)*100 infection_percentage
FROM portfolio_project.coviddeaths
WHERE location LIKE "%stan%"
ORDER BY 1,2;

-- The infection rate of each country
SELECT location, population, MAX(total_cases) as total_cases, MAX((total_cases/population))*100 infection_percentage
FROM portfolio_project.coviddeaths
-- WHERE location LIKE "%stan%"
GROUP BY location, population
ORDER BY infection_percentage desc;

-- Countries with the highest total death count per population
-- We caste as unsigned because the result was not coming proper due to data types difference so we unsigned them all in MySQL
-- We filter by non null continent because otherwise continents will show up as locations as per the og dataset and we don't want that

SELECT location, MAX(cast(total_deaths as UNSIGNED)) as death_count
FROM portfolio_project.coviddeaths
WHERE continent IS NOT NULL
GROUP BY location
ORDER BY death_count desc;

-- Breaking things down by continent. Showing continents with the highest death count per population
-- Howeveer following the og project plan we'll have to run the less accurate query but the correct queries are also commented in

SELECT continent, MAX(cast(total_deaths as UNSIGNED)) as death_count -- location in place of continent
FROM portfolio_project.coviddeaths
WHERE continent IS NOT NULL -- is null in place of is not null
GROUP BY continent -- location in place of continent
ORDER BY death_count desc;

-- Calculating everything for the entire wolrd, Global Numbers
-- Use aggregate function on each column in case you want to group by date (also have to mention date in the select clause in such a case)
-- And cast as unsigned to resolve data type issue
SELECT SUM(new_cases) as total_cases, SUM(cast(new_deaths as unsigned)) as total_deaths,
SUM(cast(new_deaths as unsigned))/SUM(new_cases)*100 as death_percentage
FROM portfolio_project.coviddeaths
WHERE continent is not null
order by 1,2;

-- Total population vs vaccination
-- Once again we convert to solve data type issue and sum to get the total vaccinations then parition by will break everything up by location
-- So instead of instead of the sum continuing through all locations, it will stop after summing up each individual location then ordering by 
-- both location and date will give us an even more accurate result
-- We create a temp table just so we are able to use the new column people_vaccinated which we created in another query
DROP TABLE IF EXISTS PercentPopulationVaccinated;

CREATE TABLE PercentPopulationVaccinated (
    continent VARCHAR(255),
    location VARCHAR(255),
    date DATETIME,
    population NUMERIC,
    new_vaccinations NUMERIC,
    people_vaccinated NUMERIC
);

INSERT INTO PercentPopulationVaccinated
SELECT
    dea.continent,
    dea.location,
    dea.date,
    dea.population,
    CAST(NULLIF(vac.new_vaccinations, '') AS DECIMAL(20,2)),
    SUM(
        CAST(NULLIF(vac.new_vaccinations, '') AS SIGNED)
    ) OVER (
        PARTITION BY dea.location
        ORDER BY dea.date
    ) AS people_vaccinated
FROM portfolio_project.coviddeaths dea
JOIN portfolio_project.covidvaccinations vac
    ON dea.location = vac.location
    AND dea.date = vac.date;
SELECT *,
       (people_vaccinated / population) * 100 AS vaccination_percentage
FROM PercentPopulationVaccinated;

CREATE VIEW percent_population_vaccinated AS 
SELECT
    dea.continent,
    dea.location,
    dea.date,
    dea.population,
    CAST(NULLIF(vac.new_vaccinations, '') AS DECIMAL(20,2)),
    SUM(
        CAST(NULLIF(vac.new_vaccinations, '') AS SIGNED)
    ) OVER (
        PARTITION BY dea.location
        ORDER BY dea.date
    ) AS people_vaccinated
FROM portfolio_project.coviddeaths dea
JOIN portfolio_project.covidvaccinations vac
    ON dea.location = vac.location
    AND dea.date = vac.date
WHERE dea.continent IS NOT NULL
ORDER BY 2,3;
