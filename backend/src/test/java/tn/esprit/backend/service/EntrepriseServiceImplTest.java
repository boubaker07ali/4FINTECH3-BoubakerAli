package tn.esprit.backend.service;

import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.InjectMocks;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import tn.esprit.backend.entity.Entreprise;
import tn.esprit.backend.repository.EntrepriseRepository;
import tn.esprit.backend.service.impl.EntrepriseServiceImpl;

import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertNull;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

/** Test unitaire : la base est simulee (Mockito), on ne verifie que le service. */
@ExtendWith(MockitoExtension.class)
class EntrepriseServiceImplTest {

    @Mock
    EntrepriseRepository entrepriseRepository;

    @InjectMocks
    EntrepriseServiceImpl entrepriseService;

    private Entreprise entreprise() {
        return Entreprise.builder().id(1L).nom("Vermeg").adresse("Tunis").build();
    }

    @Test
    void getAllEntreprisesRetourneLaListe() {
        when(entrepriseRepository.findAll()).thenReturn(List.of(entreprise()));

        List<Entreprise> resultat = entrepriseService.getAllEntreprises();

        assertEquals(1, resultat.size());
        assertEquals("Vermeg", resultat.get(0).getNom());
    }

    @Test
    void addEntrepriseEnregistreEtRetourneLEntreprise() {
        Entreprise e = entreprise();
        when(entrepriseRepository.save(e)).thenReturn(e);

        assertEquals("Tunis", entrepriseService.addEntreprise(e).getAdresse());
        verify(entrepriseRepository).save(e);
    }

    @Test
    void getEntrepriseByIdRetourneNullSiInconnue() {
        when(entrepriseRepository.findById(99L)).thenReturn(Optional.empty());

        assertNull(entrepriseService.getEntrepriseById(99L));
    }

    @Test
    void deleteEntrepriseAppelleLeRepository() {
        entrepriseService.deleteEntreprise(1L);

        verify(entrepriseRepository).deleteById(1L);
    }
}
