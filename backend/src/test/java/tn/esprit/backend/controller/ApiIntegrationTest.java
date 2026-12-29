package tn.esprit.backend.controller;

import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.springframework.beans.factory.annotation.Autowired;
import org.springframework.boot.test.context.SpringBootTest;
import org.springframework.http.MediaType;
import org.springframework.test.web.servlet.MockMvc;
import org.springframework.test.web.servlet.setup.MockMvcBuilders;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.context.WebApplicationContext;
import tn.esprit.backend.entity.Entreprise;
import tn.esprit.backend.entity.Equipe;
import tn.esprit.backend.entity.Projet;
import tn.esprit.backend.entity.ProjetDetaille;
import tn.esprit.backend.repository.EntrepriseRepository;
import tn.esprit.backend.repository.EquipeRepository;
import tn.esprit.backend.repository.ProjetDetailleRepository;
import tn.esprit.backend.repository.ProjetRepository;

import java.util.ArrayList;

import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.delete;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.get;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.post;
import static org.springframework.test.web.servlet.request.MockMvcRequestBuilders.put;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.jsonPath;
import static org.springframework.test.web.servlet.result.MockMvcResultMatchers.status;

/** Test d'integration : requete HTTP -> controleur -> service -> repository -> base H2. */
@SpringBootTest
@Transactional
class ApiIntegrationTest {

    @Autowired
    WebApplicationContext context;
    @Autowired
    EntrepriseRepository entrepriseRepository;
    @Autowired
    EquipeRepository equipeRepository;
    @Autowired
    ProjetRepository projetRepository;
    @Autowired
    ProjetDetailleRepository projetDetailleRepository;

    MockMvc mvc;

    @BeforeEach
    void setUp() {
        mvc = MockMvcBuilders.webAppContextSetup(context).build();
    }

    private Entreprise uneEntreprise() {
        return entrepriseRepository.save(Entreprise.builder().nom("Vermeg").adresse("Tunis").build());
    }

    private Equipe uneEquipe() {
        return equipeRepository.save(Equipe.builder().nom("Alpha").specialite("DevOps").projets(new ArrayList<>()).build());
    }

    private Projet unProjet() {
        return projetRepository.save(Projet.builder().sujet("Paiement mobile").build());
    }

    @Test
    void entrepriseCreeePuisListee() throws Exception {
        mvc.perform(post("/entreprise/add").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"nom\":\"Sofrecom\",\"adresse\":\"Tunis\"}"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.id").isNumber());

        mvc.perform(get("/entreprises"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].nom").value("Sofrecom"));
        mvc.perform(get("/entreprise/all"))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$[0].adresse").value("Tunis"));
    }

    @Test
    void entrepriseModifieePuisSupprimee() throws Exception {
        Long id = uneEntreprise().getId();

        mvc.perform(put("/entreprise/update").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"id\":" + id + ",\"nom\":\"Vermeg\",\"adresse\":\"Sfax\"}"))
                .andExpect(status().isOk());
        mvc.perform(get("/entreprise/get/{id}", id))
                .andExpect(jsonPath("$.adresse").value("Sfax"));
        mvc.perform(delete("/entreprise/delete/{id}", id)).andExpect(status().isOk());
        mvc.perform(get("/entreprises")).andExpect(jsonPath("$").isEmpty());
    }

    @Test
    void equipeAffecteeAUneEntrepriseEtAUnProjet() throws Exception {
        Long equipe = uneEquipe().getId();
        Long entreprise = uneEntreprise().getId();
        Long projet = unProjet().getId();

        mvc.perform(put("/equipe/assign-entreprise/{e}/{en}", equipe, entreprise))
                .andExpect(status().isOk())
                .andExpect(jsonPath("$.entreprise.nom").value("Vermeg"));
        mvc.perform(put("/equipe/assign-projet/{e}/{p}", equipe, projet)).andExpect(status().isOk());
        mvc.perform(get("/equipe/by-entreprise/{id}", entreprise))
                .andExpect(jsonPath("$[0].nom").value("Alpha"));
    }

    @Test
    void equipeCrud() throws Exception {
        mvc.perform(post("/equipe/add").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"nom\":\"Beta\",\"specialite\":\"Fintech\"}"))
                .andExpect(status().isOk());
        mvc.perform(get("/equipe/all")).andExpect(jsonPath("$[0].specialite").value("Fintech"));

        Long id = uneEquipe().getId();
        mvc.perform(put("/equipe/update").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"id\":" + id + ",\"nom\":\"Gamma\",\"specialite\":\"Data\"}"))
                .andExpect(status().isOk());
        mvc.perform(get("/equipe/get/{id}", id)).andExpect(jsonPath("$.nom").value("Gamma"));
        mvc.perform(delete("/equipe/delete/{id}", id)).andExpect(status().isOk());
    }

    @Test
    void projetCrud() throws Exception {
        mvc.perform(post("/projet/add").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"sujet\":\"Scoring credit\"}"))
                .andExpect(status().isOk());
        mvc.perform(get("/projet/all")).andExpect(jsonPath("$[0].sujet").value("Scoring credit"));

        Long id = unProjet().getId();
        mvc.perform(put("/projet/update").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"id\":" + id + ",\"sujet\":\"Open banking\"}"))
                .andExpect(status().isOk());
        mvc.perform(get("/projet/get/{id}", id)).andExpect(jsonPath("$.sujet").value("Open banking"));
        mvc.perform(delete("/projet/delete/{id}", id)).andExpect(status().isOk());
    }

    @Test
    void projetDetailleAffecteAUnProjet() throws Exception {
        Long projet = unProjet().getId();
        mvc.perform(post("/projet-detaille/add").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"description\":\"API\",\"technologie\":\"Spring\",\"coutProvisoire\":1500,\"dateDebut\":\"2027-01-04\"}"))
                .andExpect(status().isOk());
        mvc.perform(get("/projet-detaille/all")).andExpect(jsonPath("$[0].technologie").value("Spring"));

        Long id = projetDetailleRepository.save(ProjetDetaille.builder().description("UI").technologie("Angular").build()).getId();
        mvc.perform(put("/projet-detaille/assign-projet/{d}/{p}", id, projet)).andExpect(status().isOk());
        mvc.perform(get("/projet-detaille/by-projet/{id}", projet))
                .andExpect(jsonPath("$[0].description").value("UI"));
        mvc.perform(put("/projet-detaille/update").contentType(MediaType.APPLICATION_JSON)
                        .content("{\"id\":" + id + ",\"description\":\"IHM\",\"technologie\":\"Angular\"}"))
                .andExpect(status().isOk());
        mvc.perform(get("/projet-detaille/get/{id}", id)).andExpect(jsonPath("$.description").value("IHM"));
        mvc.perform(delete("/projet-detaille/delete/{id}", id)).andExpect(status().isOk());
    }
}
